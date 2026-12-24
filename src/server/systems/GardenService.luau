--!strict
-- Garden system (phase 6, GDD part 2 § 6.3–6.4). The Jardin wagon gives 4 plots (5 at N2, 6 at
-- N3). Plant one owned seed per plot at the station; it becomes ready after the next expedition.
-- Harvest at the station: YIELD resources + 2 Graine de Sylve, plot freed, daily/side quest hook.
-- Remotes: GardenSync (S→C), GardenRequest / GardenPlant / GardenHarvest (C→S).

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Lifecycle = require(ReplicatedStorage.Shared.Core.Lifecycle)
local GardenRules = require(ReplicatedStorage.Shared.Game.GardenRules)
local TrainService = require(script.Parent.TrainService)

export type GardenApi = {
	sync: (Player) -> (),
	plant: (Player, number, string) -> any,
	harvest: (Player, number) -> any,
	getView: (Player) -> any,
}

local GardenService: Lifecycle.System = {
	name = "GardenService",
}

local REASON_TEXT: { [string]: string } = {
	no_wagon = "Aucun Wagon Jardin.",
	wrong_station = "Le jardin n'est accessible qu'à quai.",
	invalid_plot = "Parcelle invalide.",
	plot_occupied = "Parcelle déjà plantée.",
	unknown_seed = "Graine inconnue.",
	missing_seed = "Graine indisponible.",
	empty = "Parcelle vide.",
	not_ready = "La plante n'est pas encore prête (expédition suivante).",
	not_ready_profile = "Profil indisponible.",
	passenger_readonly = "Le Jardin est réservé au chef de convoi (consultation seulement).",
}

GardenService.init = function(context)
	local guard = context.guard :: any
	local logger: any = context.logger.child("Garden")
	local audio: any = context.audio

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

	-- GDD part 2 § 7: Garden plots are owner-only while a convoy is active; passengers may
	-- consult the view but cannot plant or harvest on the chief's train.
	local function isPassengerReadonly(player: Player): boolean
		if isAtStation() then
			return false
		end
		local boarding: any = context.boarding
		if boarding == nil then
			return false
		end
		return not boarding:isChief(player)
	end

	local function viewFor(player: Player): any
		local profile = getProfile(player)
		if profile == nil then
			return { hasWagon = false, maxPlots = 0, plots = {}, seeds = {}, atStation = false }
		end
		return GardenRules.view(profile, isAtStation())
	end

	local syncEvent: RemoteEvent = guard:createEvent("GardenSync")
	local syncPlayer: (Player) -> ()

	syncPlayer = function(player: Player)
		syncEvent:FireClient(player, viewFor(player))
	end

	guard:createEvent("GardenRequest", function(player: Player)
		syncPlayer(player)
	end)

	guard:createEvent("GardenPlant", function(player: Player, plotIndex: any, seedId: any)
		if type(plotIndex) ~= "number" or plotIndex ~= math.floor(plotIndex) then
			guard:notify(player, { text = "Parcelle invalide.", kind = "warn" })
			return
		end
		if type(seedId) ~= "string" or seedId == "" or #seedId > 64 then
			guard:notify(player, { text = "Graine inconnue.", kind = "warn" })
			return
		end
		local api: GardenApi = context.garden
		api.plant(player, plotIndex, seedId)
	end)

	guard:createEvent("GardenHarvest", function(player: Player, plotIndex: any)
		if type(plotIndex) ~= "number" or plotIndex ~= math.floor(plotIndex) then
			guard:notify(player, { text = "Parcelle invalide.", kind = "warn" })
			return
		end
		local api: GardenApi = context.garden
		api.harvest(player, plotIndex)
	end)

	local api: GardenApi = {
		sync = syncPlayer,
		getView = viewFor,
		plant = function(player: Player, plotIndex: number, seedId: string): any
			local result: any = nil
			if isPassengerReadonly(player) then
				guard:notify(player, { text = REASON_TEXT.passenger_readonly, kind = "warn" })
				return { ok = false, reason = "passenger_readonly" }
			end
			local atStation = isAtStation()
			mutateProfile(player, function(profile)
				result = GardenRules.plant(profile, plotIndex, seedId, atStation)
			end)
			if result == nil then
				result = { ok = false, reason = "not_ready_profile" }
			end
			if result.ok then
				guard:notify(player, {
					text = string.format(
						"Graine plantée : %s (parcelle %d). Récolte après l'expédition suivante.",
						result.seedName or seedId,
						plotIndex
					),
					kind = "gain",
				})
				if audio ~= nil then
					audio:playFor(player, "harvest")
				end
				logger.info("Seed planted", { player = player.Name, plot = plotIndex, seed = seedId })
			else
				guard:notify(player, { text = REASON_TEXT[result.reason] or "Plantation impossible.", kind = "warn" })
			end
			syncPlayer(player)
			return result
		end,
		harvest = function(player: Player, plotIndex: number): any
			local result: any = nil
			if isPassengerReadonly(player) then
				guard:notify(player, { text = REASON_TEXT.passenger_readonly, kind = "warn" })
				return { ok = false, reason = "passenger_readonly" }
			end
			local atStation = isAtStation()
			mutateProfile(player, function(profile)
				result = GardenRules.harvest(profile, plotIndex, atStation)
			end)
			if result == nil then
				result = { ok = false, reason = "not_ready_profile" }
			end
			if result.ok then
				guard:notify(player, {
					text = string.format(
						"Récolte : +%d %s, Graine de Sylve ×%d.",
						result.amount,
						result.resourceName,
						result.seedRewardAmount
					),
					kind = "gain",
				})
				if audio ~= nil then
					audio:playFor(player, "harvest")
				end
				local quest: any = context.quest
				if quest ~= nil then
					quest.onGardenHarvest(player, 1)
				end
				logger.info("Plot harvested", { player = player.Name, plot = plotIndex, seed = result.seedId })
			else
				guard:notify(player, { text = REASON_TEXT[result.reason] or "Récolte impossible.", kind = "warn" })
			end
			syncPlayer(player)
			return result
		end,
	}
	context.garden = api
	context.gardenConnections = {}

	logger.info("Garden system initialized", { maxPlots = GardenRules.MAX_PLOTS })
end

GardenService.stop = function(context)
	context.gardenConnections = nil
	context.garden = nil
end

return GardenService
