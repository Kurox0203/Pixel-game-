--!strict
-- Progression system (phase 6, GDD part 2 § 6.5): single XP ledger (profile.quests.xp) and
-- ranks 1..30 with 5 Prismes per rank, titles at 5/10/20/30 and decoration slots at 10/20/30.
-- Other systems add XP inside their own profile mutation via ProgressionRules.applyXp, then call
-- context.progression:announce(player, summary) outside the mutation to notify rank-ups.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Lifecycle = require(ReplicatedStorage.Shared.Core.Lifecycle)
local ProgressionRules = require(ReplicatedStorage.Shared.Game.ProgressionRules)
local TrainService = require(script.Parent.TrainService)

export type ProgressionApi = {
	addXp: (ProgressionApi, Player, number, string?) -> any,
	announce: (ProgressionApi, Player, any) -> (),
	getSummary: (ProgressionApi, Player) -> any,
}

local ProgressionService: Lifecycle.System = {
	name = "ProgressionService",
}

ProgressionService.init = function(context)
	local guard = context.guard :: any
	local logger: any = context.logger.child("Progression")
	local audio: any = context.audio

	local function mutateProfile(player: Player, mutate: (any) -> ()): boolean
		local runtime: any = context.trainRuntime
		if runtime == nil then
			return false
		end
		return runtime:updateProfile(TrainService.playerKey(player), mutate) == true
	end

	local function summaryFor(profile: any): any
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

	local function announceSummary(player: Player, summary: any)
		if type(summary) ~= "table" then
			return
		end
		if type(summary.ranksGained) == "number" and summary.ranksGained > 0 then
			guard:notify(player, {
				text = string.format(
					"Rang %d atteint ! +%d Prismes.",
					summary.newRank,
					summary.prismes or (summary.ranksGained * ProgressionRules.PRISMES_PER_RANK)
				),
				kind = "gain",
			})
			if audio ~= nil then
				audio:playFor(player, "quest_claim")
			end
			for _, title in summary.newTitles or {} do
				guard:notify(player, { text = string.format("Titre débloqué : « %s ».", title), kind = "gain" })
			end
		end
	end

	local api: ProgressionApi = {
		addXp = function(_self: ProgressionApi, player: Player, amount: number, source: string?): any
			local summary: any = nil
			mutateProfile(player, function(profile)
				summary = ProgressionRules.applyXp(profile, amount, source)
			end)
			if summary ~= nil then
				announceSummary(player, summary)
				if summary.ranksGained > 0 then
					logger.info("Rank up", { player = player.Name, rank = summary.newRank, source = source })
				end
			end
			return summary
		end,
		announce = function(_self: ProgressionApi, player: Player, summary: any)
			announceSummary(player, summary)
		end,
		getSummary = function(_self: ProgressionApi, player: Player): any
			local runtime: any = context.trainRuntime
			if runtime == nil then
				return nil
			end
			local profile = runtime:getProfile(TrainService.playerKey(player))
			if profile == nil then
				return nil
			end
			return summaryFor(profile)
		end,
	}
	context.progression = api

	logger.info("Progression system initialized", { maxRank = ProgressionRules.MAX_RANK })
end

ProgressionService.stop = function(context)
	context.progression = nil
end

return ProgressionService
