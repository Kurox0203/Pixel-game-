-- Unit tests for the pure quest rules and the Forêt line quests 1 to 5 definitions.

local QuestRules = require("../../src/shared/Game/QuestRules")
local QuestDefs = require("../../src/shared/Config/QuestDefs")

local DEFS = QuestDefs.FORET_LINE

local function state(line, id: string): string?
	return QuestRules.getState(line, id)
end

local function progress(line, id: string): number
	return QuestRules.getProgress(line, id)
end

return function(t)
	t:test("Line defines 12 ordered quests with GDD objectives and rewards", function()
		t:equal(#DEFS, 12)
		local ids: { [string]: boolean } = {}
		for index, def in DEFS do
			t:equal(def.order, index)
			t:isTrue(ids[def.id] ~= true, "unique quest id " .. def.id)
			ids[def.id] = true
			t:equal(#def.objectives, 1, "v0: one objective per quest")
			t:equal(QuestDefs.BY_ID[def.id], def)
		end
		local q1 = QuestDefs.BY_ID.foret_1_bienvenue
		t:equal(q1.name, "Bienvenue à bord")
		t:equal(q1.objectives[1].kind, "board")
		t:equal(q1.objectives[1].target, 1)
		t:equal(q1.reward.xp, 50)
		t:equal(q1.reward.baits.AppatDeSylve, 3)
		t:equal(q1.reward.toolName, "Maillet d'Éclats")
		t:equal(q1.reward.toolTier, 0)

		local q2 = QuestDefs.BY_ID.foret_2_premiere_recolte
		t:equal(q2.objectives[1].kind, "harvest")
		t:equal(q2.objectives[1].resourceId, "BoisDeSylve")
		t:equal(q2.objectives[1].target, 10)
		t:equal(q2.reward.xp, 100)
		t:equal(q2.reward.resources.FibreDeMousse, 10)

		local q3 = QuestDefs.BY_ID.foret_3_echo_a_bord
		t:equal(q3.objectives[1].kind, "tame")
		t:equal(q3.reward.xp, 100)
		t:equal(q3.reward.baits.AppatDeSylve, 5)

		local q4 = QuestDefs.BY_ID.foret_4_coffre_champignon
		t:equal(q4.objectives[1].kind, "chest")
		t:equal(q4.objectives[1].chestId, "Chest")
		t:equal(q4.reward.seeds.GraineDeSylve, true)

		local q5 = QuestDefs.BY_ID.foret_5_cle_de_la_sylve
		t:equal(q5.objectives[1].kind, "secret")
		t:equal(q5.objectives[1].biomeId, "Foret")
		t:equal(q5.reward.xp, 250)
		t:equal(q5.reward.title, "Ami de la Sylve")

		local q6 = QuestDefs.BY_ID.ligne_6_premier_convoi
		t:equal(q6.objectives[1].kind, "tier")
		t:equal(q6.objectives[1].target, 1)
		t:equal(q6.reward.decor, "FanionDeLaSylve")
		local q12 = QuestDefs.BY_ID.ligne_12_originel
		t:equal(q12.objectives[1].kind, "tier")
		t:equal(q12.objectives[1].target, 5)
		t:equal(q12.reward.title, "Légende du Rail")
		t:equal(q12.reward.skin, "BlockExpressOriginel")
		t:equal(#QuestDefs.SIDE, 5)
		t:equal(#QuestDefs.DAILY_POOL, 8)
		for _, side in QuestDefs.SIDE do
			t:equal(side.order, table.find(QuestDefs.SIDE, side))
			t:equal(QuestDefs.BY_ID[side.id], side)
		end
		for _, daily in QuestDefs.DAILY_POOL do
			t:equal(QuestDefs.BY_ID[daily.id], daily)
		end
	end)

	t:test("normalize initializes, clamps and repairs the quest line", function()
		local line = {}
		QuestRules.normalize(line, DEFS)
		for index, def in DEFS do
			t:isTrue(line[def.id] ~= nil, "entry created for " .. def.id)
			t:equal(progress(line, def.id), 0)
			t:equal(state(line, def.id), if index == 1 then "active" else "locked")
		end
		QuestRules.normalize(line, DEFS)
		t:equal(state(line, "foret_1_bienvenue"), "active", "normalize is idempotent")

		local dirty: any = {
			foret_1_bienvenue = { state = "bogus", progress = -5 },
			foret_2_premiere_recolte = { state = "locked", progress = 99 },
		}
		QuestRules.normalize(dirty, DEFS)
		t:equal(state(dirty, "foret_1_bienvenue"), "active", "first quest starts when none is started")
		t:equal(progress(dirty, "foret_1_bienvenue"), 0)
		t:equal(progress(dirty, "foret_2_premiere_recolte"), 10, "progress clamped to the target")

		local completed: any = {
			foret_5_cle_de_la_sylve = { state = "complete", progress = 0 },
		}
		QuestRules.normalize(completed, DEFS)
		t:equal(state(completed, "foret_5_cle_de_la_sylve"), "complete")
		t:equal(progress(completed, "foret_5_cle_de_la_sylve"), 1, "completed quest has full progress")

		local repaired: any = {
			foret_1_bienvenue = { state = "claimed", progress = 1 },
			foret_2_premiere_recolte = { state = "locked", progress = 0 },
		}
		QuestRules.normalize(repaired, DEFS)
		t:equal(state(repaired, "foret_2_premiere_recolte"), "active", "claimed quest unlocks the next")
		t:equal(state(repaired, "foret_3_echo_a_bord"), "locked", "only one quest unlocks at a time")
	end)

	t:test("events progress active quests in order and claiming unlocks the next quest", function()
		local line = {}
		QuestRules.normalize(line, DEFS)

		local results = QuestRules.applyEvent(line, DEFS, { kind = "board", amount = 1 })
		t:equal(#results, 1)
		t:isTrue(results[1].completedNow)
		t:equal(results[1].questId, "foret_1_bienvenue")
		t:equal(results[1].from, 0)
		t:equal(results[1].to, 1)
		t:equal(state(line, "foret_1_bienvenue"), "complete")
		t:equal(
			#QuestRules.applyEvent(line, DEFS, { kind = "board", amount = 1 }),
			0,
			"complete quest not re-progressed"
		)
		t:equal(#QuestRules.applyEvent(line, DEFS, { kind = "harvest", resourceId = "BoisDeSylve", amount = 10 }), 0)
		t:equal(state(line, "foret_2_premiere_recolte"), "locked", "locked quests ignore events")

		local claim1 = QuestRules.claim(line, DEFS, "foret_1_bienvenue")
		t:isTrue(claim1.ok)
		t:equal(claim1.reward.xp, 50)
		t:equal(claim1.nextUnlocked.id, "foret_2_premiere_recolte")
		t:equal(state(line, "foret_1_bienvenue"), "claimed")
		t:equal(state(line, "foret_2_premiere_recolte"), "active")
		local again = QuestRules.claim(line, DEFS, "foret_1_bienvenue")
		t:isFalse(again.ok)
		t:equal(again.reason, "already_claimed")

		-- Quest 2 wants 10 Bois de Sylve: other resources are ignored, progress is capped.
		t:equal(#QuestRules.applyEvent(line, DEFS, { kind = "harvest", resourceId = "Sporange", amount = 10 }), 0)
		results = QuestRules.applyEvent(line, DEFS, { kind = "harvest", resourceId = "BoisDeSylve", amount = 4 })
		t:equal(#results, 1)
		t:equal(results[1].to, 4)
		t:isFalse(results[1].completedNow)
		t:equal(state(line, "foret_2_premiere_recolte"), "active")
		results = QuestRules.applyEvent(line, DEFS, { kind = "harvest", resourceId = "BoisDeSylve", amount = 7 })
		t:equal(results[1].from, 4)
		t:equal(results[1].to, 10, "capped at 10")
		t:isTrue(results[1].completedNow)
		t:deepEqual(QuestRules.claimable(line, DEFS), { "foret_2_premiere_recolte" })
		t:equal(QuestRules.claim(line, DEFS, "foret_2_premiere_recolte").nextUnlocked.id, "foret_3_echo_a_bord")

		-- Quest 3: Tamed event; quest 4: only the path chest Chest counts; quest 5: only Foret.
		t:isTrue(QuestRules.applyEvent(line, DEFS, { kind = "tame", amount = 1 })[1].completedNow)
		t:equal(QuestRules.claim(line, DEFS, "foret_3_echo_a_bord").nextUnlocked.id, "foret_4_coffre_champignon")
		t:equal(#QuestRules.applyEvent(line, DEFS, { kind = "chest", chestId = "ChestHidden" }), 0)
		t:isTrue(QuestRules.applyEvent(line, DEFS, { kind = "chest", chestId = "Chest" })[1].completedNow)
		t:equal(QuestRules.claim(line, DEFS, "foret_4_coffre_champignon").nextUnlocked.id, "foret_5_cle_de_la_sylve")
		t:equal(#QuestRules.applyEvent(line, DEFS, { kind = "secret", biomeId = "Desert" }), 0)
		t:isTrue(QuestRules.applyEvent(line, DEFS, { kind = "secret", biomeId = "Foret" })[1].completedNow)
		t:deepEqual(QuestRules.claimable(line, DEFS), { "foret_5_cle_de_la_sylve" })
		local claim5 = QuestRules.claim(line, DEFS, "foret_5_cle_de_la_sylve")
		t:isTrue(claim5.ok)
		t:equal(claim5.nextUnlocked.id, "ligne_6_premier_convoi")
		t:equal(claim5.reward.title, "Ami de la Sylve")
		t:deepEqual(QuestRules.claimable(line, DEFS), {})
		for index = 1, 5 do
			t:equal(state(line, DEFS[index].id), "claimed")
		end
		t:equal(state(line, "ligne_6_premier_convoi"), "active")
	end)

	t:test("claim rejects unknown, locked and active quests; bad events are ignored", function()
		local line = {}
		QuestRules.normalize(line, DEFS)
		t:equal(QuestRules.claim(line, DEFS, "missing").reason, "unknown")
		t:equal(QuestRules.claim(line, DEFS, "foret_2_premiere_recolte").reason, "locked")
		t:equal(QuestRules.claim(line, DEFS, "foret_1_bienvenue").reason, "not_complete")
		t:equal(state(line, "foret_1_bienvenue"), "active", "failed claims do not change state")
		t:equal(#QuestRules.claimable(line, DEFS), 0)

		t:equal(#QuestRules.applyEvent(line, DEFS, { kind = "board", amount = 0 }), 0)
		t:equal(#QuestRules.applyEvent(line, DEFS, { kind = "board", amount = -2 }), 0)
		t:equal(#QuestRules.applyEvent(line, DEFS, { kind = "board", amount = 0 / 0 }), 0)
		t:equal(#QuestRules.applyEvent(line, DEFS, { kind = "unknown" }), 0)
		t:equal(#QuestRules.applyEvent(line, DEFS, nil :: any), 0)
		t:equal(state(line, "foret_1_bienvenue"), "active")
		t:isTrue(QuestRules.applyEvent(line, DEFS, { kind = "board" })[1].completedNow, "default amount is 1")
	end)
end
