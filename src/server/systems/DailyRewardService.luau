--!strict
-- Daily login reward system (phase 6, GDD part 2 § 6.9): 7-day cycle, UTC day keys, 36 h grace
-- period, idempotent claim. Remotes: DailySync (S→C), DailyRequest / DailyClaim (C→S).
-- The clock is read through context.clock when set (tests), otherwise os.time().

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Lifecycle = require(ReplicatedStorage.Shared.Core.Lifecycle)
local DailyRules = require(ReplicatedStorage.Shared.Game.DailyRules)
local TrainService = require(script.Parent.TrainService)

export type DailyApi = {
	sync: (Player) -> (),
	claim: (Player) -> any,
	getView: (Player) -> any,
}

local DailyRewardService: Lifecycle.System = {
	name = "DailyRewardService",
}

DailyRewardService.init = function(context)
	local guard = context.guard :: any
	local logger: any = context.logger.child("Daily")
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

	local function viewFor(player: Player): any
		local profile = getProfile(player)
		if profile == nil then
			return { canClaim = false, days = {}, streak = 0, nextDay = 1, error = "profile" }
		end
		return DailyRules.view(profile, nowSeconds())
	end

	local syncEvent: RemoteEvent = guard:createEvent("DailySync")
	local syncPlayer: (Player) -> ()

	syncPlayer = function(player: Player)
		syncEvent:FireClient(player, viewFor(player))
	end

	guard:createEvent("DailyRequest", function(player: Player)
		syncPlayer(player)
	end)

	local api: DailyApi = {
		sync = syncPlayer,
		getView = viewFor,
		claim = function(player: Player): any
			local now = nowSeconds()
			local result: any = nil
			mutateProfile(player, function(profile)
				result = DailyRules.claim(profile, now)
			end)
			if result == nil then
				result = { ok = false, reason = "invalid_clock" }
			end
			if result.ok then
				guard:notify(player, { text = result.text or "Récompense réclamée !", kind = "gain" })
				if audio ~= nil then
					audio:playFor(player, "quest_claim")
				end
				logger.info("Daily reward claimed", { player = player.Name, day = result.day, streak = result.streak })
			else
				guard:notify(player, {
					text = DailyRules.REASON_TEXT[result.reason] or "Récompense indisponible.",
					kind = "info",
				})
			end
			syncPlayer(player)
			return result
		end,
	}
	context.daily = api
	context.dailyConnections = {}

	guard:createEvent("DailyClaim", function(player: Player)
		local daily: DailyApi = context.daily
		daily.claim(player)
	end)

	logger.info("Daily reward system initialized", { cycleDays = DailyRules.CYCLE_DAYS })
end

DailyRewardService.stop = function(context)
	context.dailyConnections = nil
	context.daily = nil
end

return DailyRewardService
