-- Unit tests for phase 6 quest data and pure rules: 12 line quests, 5 side quests, 8-quest daily
-- pool (deterministic 3-per-day pick), independent quests normalization and typed event matching.

local QuestDefs = require("../../src/shared/Config/QuestDefs")
local QuestRules = require("../../src/shared/Game/QuestRules")
local DailyQuestRules = require("../../src/shared/Game/DailyQuestRules")

local function state(entries, id: string): string?
	return QuestRules.getState(entries, id)
end

return function(t)
	t:test("line quests 6 to 12 and side/daily pools match the GDD", function()
		local line = QuestDefs.LINE
		t:equal(#line, 12)
		t:equal(QuestDefs.FORET_LINE, line)
		local expectedKinds = {
			[6] = { "tier", 1 },
			[7] = { "unlock", nil, "Desert" },
			[8] = { "secret", nil, "Desert" },
			[9] = { "wagon", nil, nil, nil, "laboratoire" },
			[10] = { "unlock", nil, "RoyaumeGlace" },
			[11] = { "unlock", 2 },
			[12] = { "tier", 5 },
		}
		for index, expected in expectedKinds do
			local def = line[index]
			t:isTrue(def ~= nil, "quest " .. index .. " exists")
			local objective = def.objectives[1]
			t:equal(objective.kind, expected[1], "quest " .. index .. " kind")
			if expected[2] ~= nil then
				t:equal(objective.target, expected[2], "quest " .. index .. " target")
			end
			if expected[3] ~= nil then
				t:equal(objective.biomeId, expected[3])
			end
			if expected[4] ~= nil then
				t:equal(objective.chestId, expected[4])
			end
			if expected[5] ~= nil then
				t:equal(objective.wagonId, expected[5])
			end
		end
		t:equal(line[8].reward.title, "Marchand de Verre")
		t:equal(line[9].reward.baits.AppatMineral, 5)
		t:equal(line[12].reward.title, "Légende du Rail")
		t:equal(line[12].reward.skin, "BlockExpressOriginel")

		local sideIds = {}
		for index, side in QuestDefs.SIDE do
			sideIds[side.id] = true
			t:equal(side.order, index)
			t:equal(#side.objectives, 1)
		end
		t:isTrue(sideIds.side_serre_convoi and sideIds.side_echos_foret and sideIds.side_chasseur_chroma)
		t:isTrue(sideIds.side_coffre_cache and sideIds.side_premier_coeur)
		t:equal(QuestDefs.SIDE[1].reward.blueprints.Jardin, true)
		t:equal(QuestDefs.SIDE[2].objectives[1].target, 5)
		t:equal(QuestDefs.SIDE[4].objectives[1].chestId, "ChestHidden")
		t:equal(#QuestDefs.DAILY_POOL, 8)
		for _, daily in QuestDefs.DAILY_POOL do
			t:isTrue(daily.reward.prismes == 10, daily.id .. " daily gives 10 Prismes")
			t:isTrue(daily.reward.xp == 80, daily.id .. " daily gives 80 XP")
		end
	end)

	t:test("daily pick is deterministic, unique and changes across days", function()
		local first = DailyQuestRules.pickForDay(20000, QuestDefs.DAILY_POOL)
		local second = DailyQuestRules.pickForDay(20000, QuestDefs.DAILY_POOL)
		t:equal(#first, 3)
		t:equal(#second, 3)
		for index = 1, 3 do
			t:equal(first[index].id, second[index].id, "same day -> same pick")
		end
		local seenSets = {}
		local distinct = 0
		for day = 20000, 20020 do
			local picked = DailyQuestRules.pickForDay(day, QuestDefs.DAILY_POOL)
			local ids = {
				picked[1].id,
				picked[2].id,
				picked[3].id,
			}
			table.sort(ids)
			t:isTrue(ids[1] ~= ids[2] and ids[2] ~= ids[3] and ids[1] ~= ids[3], "unique ids")
			local key = table.concat(ids, ",")
			if not seenSets[key] then
				seenSets[key] = true
				distinct += 1
			end
		end
		t:isTrue(distinct >= 4, "selection varies across days")
		t:equal(DailyQuestRules.dayKey(1700006400), 19676)
		t:equal(DailyQuestRules.dayKey(1700006400 + 86399), 19676)
		t:equal(DailyQuestRules.dayKey(1700006400 + 86400), 19677)
		t:equal(#DailyQuestRules.pickForDay(1, {}), 0)
	end)

	t:test("daily normalize resets progress on a new day and keeps claims within the day", function()
		local pool = QuestDefs.DAILY_POOL
		local defs = DailyQuestRules.pickForDay(20000, pool)
		local daily = {}
		DailyQuestRules.normalize(daily, "D20000", defs)
		t:equal(daily.dayKey, "D20000")
		for _, def in defs do
			t:equal(state(daily.entries, def.id), "active")
			t:equal(QuestRules.getProgress(daily.entries, def.id), 0)
		end
		local firstId = defs[1].id
		local results = QuestRules.applyEvent(
			daily.entries,
			defs,
			{ kind = defs[1].objectives[1].kind, amount = 99, resourceId = defs[1].objectives[1].resourceId }
		)
		t:equal(#results, 1)
		t:isTrue(results[1].completedNow)
		t:isTrue(QuestRules.claim(daily.entries, defs, firstId).ok)
		t:equal(state(daily.entries, firstId), "claimed")

		DailyQuestRules.normalize(daily, "D20000", defs)
		t:equal(state(daily.entries, firstId), "claimed", "same day keeps claims")
		local nextDefs = DailyQuestRules.pickForDay(20001, pool)
		DailyQuestRules.normalize(daily, "D20001", nextDefs)
		t:equal(daily.dayKey, "D20001")
		for _, def in nextDefs do
			t:equal(state(daily.entries, def.id), "active", "new day resets entries")
			t:equal(QuestRules.getProgress(daily.entries, def.id), 0)
		end
	end)

	t:test("independent quests are all active and typed events match filters", function()
		local side = {}
		QuestRules.normalizeIndependent(side, QuestDefs.SIDE)
		for _, def in QuestDefs.SIDE do
			t:equal(state(side, def.id), "active")
		end
		local results = QuestRules.applyEvent(side, QuestDefs.SIDE, { kind = "craft", recipeId = "appat_sylve" })
		t:equal(#results, 1)
		t:equal(results[1].questId, "side_serre_convoi")
		t:isTrue(results[1].completedNow)
		t:isTrue(QuestRules.claim(side, QuestDefs.SIDE, "side_serre_convoi").ok)
		t:isNil(QuestRules.claim(side, QuestDefs.SIDE, "side_serre_convoi").nextUnlocked)
		t:equal(#QuestRules.applyEvent(side, QuestDefs.SIDE, { kind = "craft" }), 0, "claimed side quest is done")
		t:equal(#QuestRules.applyEvent(side, QuestDefs.SIDE, { kind = "discover", amount = 5 }), 1)
		t:equal(#QuestRules.applyEvent(side, QuestDefs.SIDE, { kind = "chest", chestId = "Chest" }), 0)
		t:equal(#QuestRules.applyEvent(side, QuestDefs.SIDE, { kind = "chest", chestId = "ChestHidden" }), 1)
		t:equal(#QuestRules.applyEvent(side, QuestDefs.SIDE, { kind = "chroma_tame" }), 1)
		t:equal(#QuestRules.applyEvent(side, QuestDefs.SIDE, { kind = "heart" }), 1)

		-- Dirty side entries are clamped and repaired.
		local dirty = {
			side_serre_convoi = { state = "bogus", progress = -3 },
			side_coffre_cache = { state = "complete", progress = 0 },
		}
		QuestRules.normalizeIndependent(dirty, QuestDefs.SIDE)
		t:equal(state(dirty, "side_serre_convoi"), "active")
		t:equal(QuestRules.getProgress(dirty, "side_serre_convoi"), 0)
		t:equal(QuestRules.getProgress(dirty, "side_coffre_cache"), 1)
	end)

	t:test("the 12-quest line can be completed from tier, unlock, secret and wagon events", function()
		local line = {}
		local defs = QuestDefs.LINE
		QuestRules.normalize(line, defs)
		local board = { kind = "board" }
		local harvest = { kind = "harvest", resourceId = "BoisDeSylve", amount = 10 }
		local tame = { kind = "tame" }
		local chest = { kind = "chest", chestId = "Chest" }
		local secretForet = { kind = "secret", biomeId = "Foret" }
		local sequence = {
			{ event = board, claim = "foret_1_bienvenue" },
			{ event = harvest, claim = "foret_2_premiere_recolte" },
			{ event = tame, claim = "foret_3_echo_a_bord" },
			{ event = chest, claim = "foret_4_coffre_champignon" },
			{ event = secretForet, claim = "foret_5_cle_de_la_sylve" },
			{ event = { kind = "tier", amount = 1 }, claim = "ligne_6_premier_convoi" },
			{ event = { kind = "unlock", biomeId = "Desert" }, claim = "ligne_7_cap_dunes" },
			{ event = { kind = "secret", biomeId = "Desert" }, claim = "ligne_8_secret_dunes" },
			{ event = { kind = "wagon", wagonId = "laboratoire" }, claim = "ligne_9_laboratoire" },
			{ event = { kind = "unlock", biomeId = "RoyaumeGlace" }, claim = "ligne_10_cap_givre" },
		}
		for _, step in sequence do
			local results = QuestRules.applyEvent(line, defs, step.event)
			t:equal(#results, 1, "event progresses " .. step.claim)
			t:isTrue(results[1].completedNow)
			local claim = QuestRules.claim(line, defs, step.claim)
			t:isTrue(claim.ok, "claim " .. step.claim)
		end
		t:equal(state(line, "ligne_11_nuages_fournaise"), "active")
		local partial = QuestRules.applyEvent(line, defs, { kind = "unlock", biomeId = "IlesCelestes" })
		t:equal(partial[1].to, 1)
		t:isFalse(partial[1].completedNow)
		local done = QuestRules.applyEvent(line, defs, { kind = "unlock", biomeId = "MondeVolcanique" })
		t:isTrue(done[1].completedNow)
		t:isTrue(QuestRules.claim(line, defs, "ligne_11_nuages_fournaise").ok)
		t:equal(state(line, "ligne_12_originel"), "active")
		local final = QuestRules.applyEvent(line, defs, { kind = "tier", amount = 5 })
		t:isTrue(final[1].completedNow)
		local lastClaim = QuestRules.claim(line, defs, "ligne_12_originel")
		t:isTrue(lastClaim.ok)
		t:isNil(lastClaim.nextUnlocked)
		t:equal(lastClaim.reward.skin, "BlockExpressOriginel")
		for _, def in defs do
			t:equal(state(line, def.id), "claimed")
		end
	end)
end
