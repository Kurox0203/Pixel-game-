-- Unit tests for pure daily login rewards (phase 6, GDD part 2 § 6.9): 7-day cycle (cosmetics
-- and consumables only, never power), 36 h grace, UTC day keys, idempotent claims and views.

local DailyRules = require("../../src/shared/Game/DailyRules")
local ProfileTemplate = require("../../src/server/Data/ProfileTemplate")

local DAY = 86400
local BASE = 1700006400 -- exact UTC day boundary (19676)

return function(t)
	t:test("fresh view shows day 1 today and 7 GDD rewards", function()
		local profile = ProfileTemplate.new()
		local view = DailyRules.view(profile, BASE)
		t:equal(view.streak, 0)
		t:equal(view.nextDay, 1)
		t:equal(view.canClaim, true)
		t:equal(view.claimedToday, false)
		t:equal(#view.days, 7)
		t:equal(view.days[1].state, "today")
		t:equal(view.days[2].state, "upcoming")
		t:equal(view.nextLabel, "10 Prismes + 5 Appâts de Sylve")
		t:equal(view.streakText, "Série : 0/7 jours")
		t:equal(DailyRules.dayKey(BASE), 19676)
		t:equal(DailyRules.rewardLabel(8), "10 Prismes + 5 Appâts de Sylve")
		t:equal(DailyRules.rewardLabel(7), "40 Prismes + Casquette de chef de gare")
	end)

	t:test("claims follow the 7-day cycle and pay exactly once per day", function()
		local profile = ProfileTemplate.new()
		local result = DailyRules.claim(profile, BASE)
		t:isTrue(result.ok)
		t:equal(result.day, 1)
		t:equal(result.streak, 1)
		t:equal(profile.cosmetics.prismes, 10)
		t:equal(profile.items.baits.AppatDeSylve, 5)
		t:equal(profile.daily.streak, 1)
		t:equal(profile.daily.lastClaimAt, BASE)
		local again = DailyRules.claim(profile, BASE + 3600)
		t:isFalse(again.ok)
		t:equal(again.reason, "already_claimed")
		t:equal(profile.cosmetics.prismes, 10)
		t:equal(profile.items.baits.AppatDeSylve, 5)
		local view = DailyRules.view(profile, BASE + 3600)
		t:equal(view.claimedToday, true)
		t:equal(view.canClaim, false)
		t:equal(view.days[1].state, "claimed")
		t:equal(view.days[2].state, "upcoming")

		-- D2: 15 Prismes.
		local day2 = DailyRules.claim(profile, BASE + DAY)
		t:isTrue(day2.ok)
		t:equal(day2.day, 2)
		t:equal(profile.cosmetics.prismes, 25)
		t:equal(profile.items.baits.AppatDeSylve, 5)

		-- D3: 2 seeds of an unlocked biome + 3 baits.
		local day3 = DailyRules.claim(profile, BASE + 2 * DAY)
		t:equal(day3.day, 3)
		t:equal(profile.items.seeds.GraineDeSylve, 2)
		t:equal(profile.items.baits.AppatDeSylve, 8)

		-- D4: 20 Prismes + 1 Appât Royal.
		local day4 = DailyRules.claim(profile, BASE + 3 * DAY)
		t:equal(day4.day, 4)
		t:equal(profile.cosmetics.prismes, 45)
		t:equal(profile.items.baits.AppatRoyalDeSylve, 1)

		-- D5: 15 Prismes + 10 Fibre de Mousse, 10 Bois de Sylve.
		DailyRules.claim(profile, BASE + 4 * DAY)
		t:equal(profile.cosmetics.prismes, 60)
		t:equal(profile.resources.FibreDeMousse, 10)
		t:equal(profile.resources.BoisDeSylve, 10)

		-- D6: 25 Prismes + 3 Appâts Royaux.
		local day6 = DailyRules.claim(profile, BASE + 5 * DAY)
		t:equal(day6.day, 6)
		t:equal(profile.cosmetics.prismes, 85)
		t:equal(profile.items.baits.AppatRoyalDeSylve, 4)

		-- D7: 40 Prismes + cosmetic hat, never power.
		local day7 = DailyRules.claim(profile, BASE + 6 * DAY)
		t:equal(day7.day, 7)
		t:equal(profile.cosmetics.prismes, 125)
		t:equal(profile.cosmetics.owned.CasquetteDeChefDeGare, true)
		t:equal(day7.cosmetic, "Casquette de chef de gare")
		t:equal(profile.items.toolTier, 0, "daily rewards never grant power")

		-- Wrap to day 1 on the next consecutive day.
		local day8 = DailyRules.claim(profile, BASE + 7 * DAY)
		t:equal(day8.day, 1)
		t:equal(profile.daily.streak, 1)
		t:equal(profile.cosmetics.prismes, 135)
		t:equal(profile.items.baits.AppatDeSylve, 13)
	end)

	t:test("day 3 seeds pick an unlocked biome and add to existing counts", function()
		local profile = ProfileTemplate.new()
		profile.unlocks.biomes.Desert = true
		profile.items.seeds.GraineDeSylve = true -- legacy boolean seed counts as 1
		profile.daily.streak = 2
		profile.daily.lastClaimKey = DailyRules.dayKey(BASE + DAY)
		profile.daily.lastClaimAt = BASE + DAY
		local day3 = DailyRules.claim(profile, BASE + 2 * DAY)
		t:isTrue(day3.ok)
		t:equal(day3.day, 3)
		-- day key 19678: pool {Sylve, Ambre}, index = (19678 % 2) + 1 = 1 → Graine de Sylve.
		t:equal(profile.items.seeds.GraineDeSylve, 3, "legacy true counts as 1 + 2 granted")
		t:equal(DailyRules.seedForDay(profile, 19679), "GraineDAmbre")
		local forestOnly = ProfileTemplate.new()
		t:equal(DailyRules.seedForDay(forestOnly, 19679), "GraineDeSylve")
	end)

	t:test("more than 36 h without a claim resets the streak to day 1", function()
		local profile = ProfileTemplate.new()
		DailyRules.claim(profile, BASE)
		DailyRules.claim(profile, BASE + DAY)
		local last = BASE + DAY
		t:equal(profile.daily.streak, 2)
		-- 30 h later (within the 36 h grace window): the streak continues even after midnight.
		local grace = DailyRules.claim(profile, last + 30 * 3600)
		t:isTrue(grace.ok)
		t:equal(grace.day, 3, "grace window keeps the streak")
		t:equal(grace.reset, false)
		t:equal(profile.daily.streak, 3)

		-- 37 h later: beyond the 36 h grace window, the streak resets.
		profile.daily.streak = 4
		profile.daily.lastClaimAt = BASE + 5 * DAY
		profile.daily.lastClaimKey = DailyRules.dayKey(BASE + 5 * DAY)
		local reset = DailyRules.claim(profile, BASE + 5 * DAY + 37 * 3600)
		t:isTrue(reset.ok)
		t:equal(reset.reset, true)
		t:equal(reset.day, 1)
		t:equal(profile.daily.streak, 1)
		local view = DailyRules.view(profile, BASE + 5 * DAY + 37 * 3600)
		t:equal(view.reset, false, "after the claim the streak is active again")
		t:equal(view.streak, 1)
	end)

	t:test("invalid clocks are rejected without mutation", function()
		local profile = ProfileTemplate.new()
		t:equal(DailyRules.claim(profile, 0).reason, "invalid_clock")
		t:equal(DailyRules.claim(profile, -50).reason, "invalid_clock")
		t:equal(DailyRules.claim(profile, 0 / 0).reason, "invalid_clock")
		t:equal(profile.daily.streak, 0)
		t:equal(profile.cosmetics.prismes, 0)
		t:equal(DailyRules.dayKey(0 / 0), 0)
		t:equal(DailyRules.REASON_TEXT.already_claimed, "Récompense du jour déjà réclamée.")
	end)
end
