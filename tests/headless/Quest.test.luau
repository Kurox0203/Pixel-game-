-- Headless tests for the Forêt line quests 1 to 5 (QuestService): board, harvest, tame hook,
-- path chest, Foret secret, rewards, cargo-independent resource rewards and idempotent claims.

local Harness = require("./ServerHarness")
local QuestDefs = require("../../src/shared/Config/QuestDefs")

local function hasNotification(harness, player, pattern): boolean
	for _, entry in harness:notifications(player) do
		local text = if entry.payload ~= nil then entry.payload.text else nil
		if text ~= nil and string.find(text, pattern, 1, true) ~= nil then
			return true
		end
	end
	return false
end

local function depart(harness, players)
	local board = harness.station:FindFirstChild("DepartureBoard")
	harness:moveNear(players[1], board)
	harness:trigger(harness:prompt(board), players[1])
end

local function reachIsland(harness)
	harness:advanceUntilPhase("Travel", 35)
	harness:advanceUntilPhase("Exploring", 20)
end

local function profileOf(harness, player): any
	return harness.context.trainRuntime:getProfile("Player_" .. tostring(player.UserId))
end

local function cargoTotal(profile): number
	local total = 0
	for _, value in profile.resources do
		total += value
	end
	return total
end

local function stateOf(harness, player, questId: string): string?
	local line = harness.context.quest.getLine(player)
	return if line ~= nil and line[questId] ~= nil then line[questId].state else nil
end

local function mine(harness, player, nodeName: string)
	local node = harness.island:FindFirstChild(nodeName)
	harness:moveNear(player, node)
	harness:advance(0.3)
	harness:wait(1.25)
	harness:trigger(harness:prompt(node), player)
end

local function claim(harness, player, questId: string): boolean
	harness:clearNotifications(player)
	harness:wait(0.25)
	return harness.context.quest.claim(player, questId)
end

return function(t)
	t:test("Forêt line 1-5 completes and pays its rewards through real server events", function()
		local h = Harness.new({ players = { "Alice", "Bob" } })
		local alice, bob = h.players[1], h.players[2]
		local keyA = "Player_" .. tostring(alice.UserId)

		-- Boot: the line is normalized with quest 1 active, the rest locked.
		t:equal(stateOf(h, alice, "foret_1_bienvenue"), "active")
		t:equal(stateOf(h, alice, "foret_2_premiere_recolte"), "locked")
		t:equal(stateOf(h, alice, "foret_5_cle_de_la_sylve"), "locked")
		t:equal(#h:notifications(alice), 0, "no notification at boot")

		-- Invalid claims: active not complete, locked, unknown.
		h:clearNotifications(alice)
		h:wait(0.25)
		t:isFalse(h.context.quest.claim(alice, "foret_1_bienvenue"))
		t:isTrue(hasNotification(h, alice, "Quête pas encore terminée."))
		h:clearNotifications(alice)
		h:wait(0.25)
		t:isFalse(h.context.quest.claim(alice, "foret_2_premiere_recolte"))
		t:isTrue(hasNotification(h, alice, "Quête verrouillée."))
		h:clearNotifications(alice)
		h:wait(0.25)
		t:isFalse(h.context.quest.claim(alice, "foret_inconnue"))
		t:isTrue(hasNotification(h, alice, "Quête inconnue."))

		-- Quest 1: completing happens when boarding the train.
		depart(h, { alice, bob })
		h:advanceUntilPhase("Travel", 35)
		t:equal(stateOf(h, alice, "foret_1_bienvenue"), "complete")
		t:equal(stateOf(h, bob, "foret_1_bienvenue"), "complete", "all boarded players complete quest 1")
		t:equal(stateOf(h, alice, "foret_2_premiere_recolte"), "locked")

		h:clearNotifications(alice)
		h:wait(0.25)
		t:isTrue(claim(h, alice, "foret_1_bienvenue"))
		local profile = profileOf(h, alice)
		t:equal(profile.quests.xp, 50)
		t:equal(profile.items.baits.AppatDeSylve, 3)
		t:equal(profile.items.toolTier, 0)
		t:equal(profile.quests.line.foret_1_bienvenue.state, "claimed")
		t:equal(profile.quests.line.foret_2_premiere_recolte.state, "active")
		t:isTrue(hasNotification(h, alice, "Quête réclamée : Bienvenue à bord"))
		t:isTrue(hasNotification(h, alice, "+50 XP"))
		t:isTrue(hasNotification(h, alice, "Nouvelle quête : Première récolte."))

		-- Idempotent claim: a second claim pays nothing.
		t:isFalse(claim(h, alice, "foret_1_bienvenue"))
		t:isTrue(hasNotification(h, alice, "Quête déjà réclamée."))
		profile = profileOf(h, alice)
		t:equal(profile.quests.xp, 50)
		t:equal(profile.items.baits.AppatDeSylve, 3)

		-- Bob has his own quest line and claims separately.
		h:clearNotifications(bob)
		h:wait(0.25)
		t:isTrue(h.context.quest.claim(bob, "foret_1_bienvenue"))
		t:equal(profileOf(h, bob).quests.xp, 50)
		t:equal(profileOf(h, bob).items.baits.AppatDeSylve, 3)
		t:equal(profileOf(h, alice).quests.xp, 50, "Bob's claim does not touch Alice")

		-- Quest 2: only Bois de Sylve counts (1 hit at T0 with the 2-player convoy = 11 units, capped at 10).
		reachIsland(h)
		mine(h, alice, "Node_Sporange")
		t:equal(profileOf(h, alice).quests.line.foret_2_premiere_recolte.progress, 0)
		t:equal(stateOf(h, alice, "foret_2_premiere_recolte"), "active")
		h:wait(0.25)
		mine(h, alice, "Node_BoisDeSylve")
		profile = profileOf(h, alice)
		t:equal(profile.quests.line.foret_2_premiere_recolte.progress, 10, "quest progress capped at its 10-unit goal")
		t:equal(profile.quests.line.foret_2_premiere_recolte.state, "complete")
		t:equal(profile.resources.BoisDeSylve, 11)

		-- Fill the cargo to the cap before claiming: quest rewards do not use the cargo capacity.
		h.context.trainRuntime:updateProfile(keyA, function(data)
			data.resources.Sporange = 139
		end)
		profile = profileOf(h, alice)
		t:equal(cargoTotal(profile), 150)
		h:clearNotifications(alice)
		h:wait(0.25)
		t:isTrue(h.context.quest.claim(alice, "foret_2_premiere_recolte"))
		profile = profileOf(h, alice)
		t:equal(profile.quests.xp, 150)
		t:equal(profile.resources.FibreDeMousse, 10)
		t:equal(cargoTotal(profile), 160, "quest resource reward bypasses the 150 cargo cap")
		t:equal(stateOf(h, alice, "foret_3_echo_a_bord"), "active")
		t:isTrue(hasNotification(h, alice, "Fibre de Mousse +10"))

		-- Quest 3: Tamed hook (EchoService arrives in phase 4; the hook is tested directly).
		h:wait(0.25)
		local results = h.context.quest.onTamed(alice, "Echo_Test")
		t:equal(#results, 1)
		t:isTrue(results[1].completedNow)
		t:equal(stateOf(h, alice, "foret_3_echo_a_bord"), "complete")
		h:clearNotifications(alice)
		h:wait(0.25)
		t:isTrue(h.context.quest.claim(alice, "foret_3_echo_a_bord"))
		profile = profileOf(h, alice)
		t:equal(profile.quests.xp, 250)
		t:equal(profile.items.baits.AppatDeSylve, 8, "3 + 5 baits")
		t:equal(stateOf(h, alice, "foret_4_coffre_champignon"), "active")

		-- Quest 4: opening the path chest completes it; the hidden chest would not count.
		local chest = h.island:FindFirstChild("Chest")
		h:moveNear(alice, chest)
		h:advance(0.3)
		h:trigger(h:prompt(chest), alice)
		t:equal(stateOf(h, alice, "foret_4_coffre_champignon"), "complete")
		h:clearNotifications(alice)
		h:wait(0.25)
		t:isTrue(h.context.quest.claim(alice, "foret_4_coffre_champignon"))
		profile = profileOf(h, alice)
		t:equal(profile.quests.xp, 380, "50 + 100 + 100 + 100 quest XP + 30 chest XP")
		t:isTrue(profile.items.seeds.GraineDeSylve ~= nil, "Graine de Sylve reward")
		t:equal(stateOf(h, alice, "foret_5_cle_de_la_sylve"), "active")

		-- Quest 5: solving the Foret secret through the real totems completes it.
		h.context.trainRuntime:updateProfile(keyA, function(data)
			data.resources.SeveCristalline = 3
		end)
		for index = 1, 3 do
			local totem = h.island:FindFirstChild("Totem_" .. index)
			h:moveNear(alice, totem)
			h:advance(0.3)
			h:trigger(h:prompt(totem), alice)
			if index < 3 then
				h:wait(0.25)
			end
		end
		t:isTrue(profileOf(h, alice).secrets.Foret == true)
		t:equal(stateOf(h, alice, "foret_5_cle_de_la_sylve"), "complete")
		h:clearNotifications(alice)
		h:wait(0.25)
		t:isTrue(h.context.quest.claim(alice, "foret_5_cle_de_la_sylve"))
		profile = profileOf(h, alice)
		t:equal(profile.quests.xp, 830, "quest XP 600 + chest 30 + secret 200")
		t:equal(profile.cosmetics.title, "Ami de la Sylve")
		t:equal(profile.quests.line.foret_5_cle_de_la_sylve.state, "claimed")
		t:isTrue(hasNotification(h, alice, "Quête réclamée : La clé de la Sylve"))
		t:isTrue(hasNotification(h, alice, "Titre « Ami de la Sylve »"))
		t:isTrue(hasNotification(h, alice, "Nouvelle quête : Premier convoi."))
		for index = 1, 5 do
			t:equal(stateOf(h, alice, QuestDefs.LINE[index].id), "claimed")
		end
		t:equal(stateOf(h, alice, "ligne_6_premier_convoi"), "active")
	end)

	t:test("quest progress, XP and claimed states survive a new expedition", function()
		local h = Harness.new({ players = { "Alice" } })
		local alice = h.players[1]
		depart(h, { alice })
		h:advanceUntilPhase("Travel", 35)
		t:isTrue(claim(h, alice, "foret_1_bienvenue"))
		reachIsland(h)
		mine(h, alice, "Node_BoisDeSylve")
		t:equal(profileOf(h, alice).quests.line.foret_2_premiere_recolte.state, "complete")
		h:clearNotifications(alice)
		h:wait(0.25)
		t:isTrue(h.context.quest.claim(alice, "foret_2_premiere_recolte"))
		t:equal(stateOf(h, alice, "foret_3_echo_a_bord"), "active")

		-- Return, then depart again: nothing resets or pays twice.
		local board = h.island:FindFirstChild("ReturnBoard")
		h:moveNear(alice, board)
		h:advance(0.3)
		h:trigger(h:prompt(board), alice)
		h:advanceUntilPhase("Station", 20)
		h:advance(0.3)
		depart(h, { alice })
		h:advanceUntilPhase("Travel", 35)
		local profile = profileOf(h, alice)
		t:equal(profile.quests.xp, 190, "quest XP 150 + 40 expedition XP")
		t:equal(profile.quests.line.foret_1_bienvenue.state, "claimed")
		t:equal(profile.quests.line.foret_2_premiere_recolte.state, "claimed")
		t:equal(profile.quests.line.foret_3_echo_a_bord.state, "active", "no auto-complete without a Tamed event")
		t:equal(profile.quests.line.foret_3_echo_a_bord.progress, 0)
		t:equal(profile.quests.line.foret_4_coffre_champignon.state, "locked")
		t:isFalse(h.context.quest.claim(alice, "foret_2_premiere_recolte"))
		t:equal(profileOf(h, alice).quests.xp, 190, "claiming an old quest pays nothing")
	end)
end
