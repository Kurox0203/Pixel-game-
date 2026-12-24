-- Unit tests for the pure Quests screen view model: payload building, labels, progress clamp,
-- ordering, claimable badge and the real Forêt line (board -> claim -> next quest active).

local QuestViewModel = require("../../src/shared/Game/QuestViewModel")
local QuestRules = require("../../src/shared/Game/QuestRules")
local QuestDefs = require("../../src/shared/Config/QuestDefs")
local Strings = require("../../src/shared/UI/Strings")

return function(t)
	t:test("buildPayload and fromPayload expose labels, progress, rewards and claimable badge", function()
		local defs = {
			{
				id = "q3",
				order = 3,
				name = "C",
				description = "d3",
				objectives = { { target = 2 } },
				reward = { xp = 10 },
			},
			{
				id = "q1",
				order = 1,
				name = "A",
				description = "d1",
				objectives = { { target = 10 } },
				reward = { xp = 50 },
			},
			{ id = "q2", order = 2, name = "B", description = "d2", objectives = { { target = 4 } }, reward = {} },
			{ id = "q4", order = 4, name = "D", description = "d4", objectives = { { target = 1 } }, reward = {} },
		}
		local line = {
			q1 = { state = "active", progress = 3 },
			q2 = { state = "complete", progress = 0 },
			q3 = { state = "locked", progress = 0 },
			q4 = { state = "claimed", progress = 0 },
		}
		local payload = QuestViewModel.buildPayload(line, defs, 75, function(reward)
			return "+" .. tostring(reward.xp or 0) .. " XP"
		end)
		t:equal(payload.xp, 75)
		t:equal(#payload.quests, 4)
		t:equal(payload.quests[1].id, "q1")
		t:equal(payload.quests[2].progress, 4, "complete clamps progress to total")
		t:equal(payload.quests[2].total, 4)

		local view = QuestViewModel.fromPayload(payload)
		t:equal(view.xp, 75)
		t:equal(view.xpText, "75 XP")
		t:equal(view.claimableCount, 1)
		t:equal(view.activeCount, 1)
		t:equal(view.hint, "Réclamez vos quêtes terminées.")
		t:isFalse(view.empty)
		t:equal(view.quests[1].name, "A")
		t:equal(view.quests[1].stateLabel, "En cours")
		t:equal(view.quests[1].progressText, "3/10")
		t:isFalse(view.quests[1].claimable)
		t:equal(view.quests[1].rewardText, "+50 XP")
		t:equal(view.quests[2].stateLabel, "À réclamer")
		t:equal(view.quests[2].progressText, "4/4")
		t:isTrue(view.quests[2].claimable)
		t:equal(view.quests[3].stateLabel, "Verrouillée")
		t:equal(view.quests[3].progressText, "0/2")
		t:equal(view.quests[4].stateLabel, "Réclamée")
		t:equal(view.quests[4].progressText, "1/1")
		t:isFalse(view.quests[4].claimable)
		t:equal(QuestViewModel.sortKey("active"), 1)
		t:equal(QuestViewModel.sortKey("complete"), 2)
		t:equal(QuestViewModel.sortKey("locked"), 3)
		t:equal(QuestViewModel.sortKey("claimed"), 4)
		t:equal(QuestViewModel.sortKey("???"), 99)
	end)

	t:test("fromPayload sanitises missing, malformed and out-of-range data", function()
		local empty = QuestViewModel.fromPayload(nil)
		t:isTrue(empty.empty)
		t:equal(#empty.quests, 0)
		t:equal(empty.xpText, "0 XP")
		t:equal(empty.hint, "Aucune quête disponible.")

		local view = QuestViewModel.fromPayload({
			xp = -12,
			quests = {
				{ id = "b", order = 2, state = "active", progress = 999, total = 5, name = 42 },
				"invalid",
				{ id = "a", order = 2, state = "weird", progress = 0 / 0, total = 3, rewardText = 9 },
				{ id = "c", order = 1, state = "claimed", progress = 1, total = 1 },
				{ id = "d", order = 3, state = "complete", progress = 1, total = 1 },
			},
		})
		t:equal(view.xp, 0)
		t:equal(#view.quests, 4)
		t:equal(view.quests[1].id, "c")
		t:equal(view.quests[2].id, "a", "same order sorts by id")
		t:equal(view.quests[3].id, "b")
		t:equal(view.quests[3].progress, 5, "progress clamps to total")
		t:equal(view.quests[3].progressText, "5/5")
		t:equal(view.quests[3].name, "b", "non-string name falls back to id")
		t:equal(view.quests[2].state, "locked")
		t:equal(view.quests[2].stateLabel, "Verrouillée")
		t:equal(view.quests[2].progressText, "0/3")
		t:equal(view.quests[2].rewardText, "")
		t:equal(view.activeCount, 1)
		t:equal(view.claimableCount, 1)
		t:equal(view.hint, "Réclamez vos quêtes terminées.")
		t:equal(view.quests[4].stateLabel, "À réclamer")

		local activeOnly = QuestViewModel.fromPayload({
			xp = 10,
			quests = { { id = "a", order = 1, state = "active", progress = 1, total = 2 } },
		})
		t:equal(activeOnly.hint, "Continuez la quête en cours.")
		t:equal(activeOnly.claimableCount, 0)

		local allClaimed = QuestViewModel.fromPayload({
			quests = { { id = "a", order = 1, state = "claimed", progress = 2, total = 2 } },
		})
		t:equal(allClaimed.hint, "Toutes les quêtes sont réclamées.")
		local brokenFormatter = QuestViewModel.buildPayload(
			{},
			{ { id = "x", name = "X", objectives = { { target = 1 } }, reward = {} } },
			0,
			function()
				error("formatter down")
			end
		)
		t:equal(brokenFormatter.quests[1].rewardText, "")
	end)

	t:test("real Forêt line: board completes quest 1, claim unlocks quest 2 and updates XP", function()
		local line = {}
		QuestRules.normalize(line, QuestDefs.FORET_LINE)
		local function view(xp)
			local payload = QuestViewModel.buildPayload(line, QuestDefs.FORET_LINE, xp, function(_reward)
				return "+récompense"
			end)
			return QuestViewModel.fromPayload(payload)
		end
		local initial = view(0)
		t:equal(#initial.quests, 12)
		t:equal(initial.quests[1].id, "foret_1_bienvenue")
		t:equal(initial.quests[1].stateLabel, "En cours")
		t:equal(initial.quests[1].progressText, "0/1")
		t:equal(initial.quests[2].stateLabel, "Verrouillée")
		t:equal(initial.hint, "Continuez la quête en cours.")

		QuestRules.applyEvent(line, QuestDefs.FORET_LINE, { kind = "board", amount = 1 })
		local completed = view(0)
		t:equal(completed.quests[1].stateLabel, "À réclamer")
		t:equal(completed.quests[1].progressText, "1/1")
		t:isTrue(completed.quests[1].claimable)
		t:equal(completed.claimableCount, 1)
		t:equal(completed.hint, "Réclamez vos quêtes terminées.")

		local result = QuestRules.claim(line, QuestDefs.FORET_LINE, "foret_1_bienvenue")
		t:isTrue(result.ok)
		local claimed = view(50)
		t:equal(claimed.quests[1].stateLabel, "Réclamée")
		t:isFalse(claimed.quests[1].claimable)
		t:equal(claimed.quests[2].stateLabel, "En cours")
		t:equal(claimed.quests[2].progressText, "0/10")
		t:equal(claimed.claimableCount, 0)
		t:equal(claimed.activeCount, 1)
		t:equal(claimed.xpText, "50 XP")
		t:equal(claimed.hint, "Continuez la quête en cours.")
	end)

	t:test("English translations cover quest names, descriptions, states, tabs, hints and rewards", function()
		local function en(key: string, vars: { [string]: any }?): string
			return Strings.translate("en", key, vars)
		end
		local function localize(value: string): string
			return Strings.localizeReward("en", value)
		end
		local view = QuestViewModel.fromPayload({
			xp = 75,
			rank = 2,
			xpIntoRank = 10,
			xpForNext = 100,
			quests = {
				{
					id = "foret_1_bienvenue",
					order = 1,
					state = "complete",
					progress = 1,
					total = 1,
					name = "Bienvenue à bord",
					description = "Monter à bord du convoi.",
					rewardText = "+3 Bois de Sylve · +50 XP",
				},
				{ id = "custom", order = 2, state = "active", progress = 1, total = 3, name = "Custom" },
			},
			side = {},
			daily = {},
		}, en, localize)
		t:equal(view.quests[1].name, "Welcome aboard")
		t:equal(view.quests[1].description, "Board the convoy.")
		t:equal(view.quests[1].stateLabel, "Ready to claim")
		t:equal(view.quests[1].rewardText, "+3 Sylve Wood · +50 XP")
		t:equal(view.quests[2].stateLabel, "In progress")
		t:equal(view.tabs[1].label, "Main line")
		t:equal(view.tabs[2].label, "Side quests")
		t:equal(view.tabs[3].label, "Daily quests")
		t:equal(view.hint, "Claim your finished quests.")
		t:equal(view.tabs[2].hint, "No side quest available.")
		t:equal(view.tabs[3].hint, "No daily quest today.")
		t:equal(view.rankLabel, "Rank 2")
		t:equal(view.rankText, "Rank 2 · 10/100 XP")
		t:equal(QuestViewModel.stateLabel("claimed", en), "Claimed")
		t:equal(QuestViewModel.stateLabel("locked", en), "Locked")
		local empty = QuestViewModel.fromPayload(nil, en, localize)
		t:equal(empty.hint, "No quest available.")
	end)
end
