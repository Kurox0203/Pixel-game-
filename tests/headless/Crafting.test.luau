-- Headless tests for the crafting & unlocks system (phase 6): instant recipes, first-craft XP,
-- side quest hook, 3 s delayed crafts, busy lock, requestId idempotence, atomic failures, station
-- requirement, wagon upgrades, locomotive T1 line quest hook and biome unlock (ticket consumed,
-- core kept).

local Harness = require("./ServerHarness")

local function hasNotification(harness, player, pattern): boolean
	for _, entry in harness:notifications(player) do
		local text = if entry.payload ~= nil then entry.payload.text else nil
		if text ~= nil and string.find(text, pattern, 1, true) ~= nil then
			return true
		end
	end
	return false
end

local function profileOf(harness, player): any
	return harness.context.trainRuntime:getProfile("Player_" .. tostring(player.UserId))
end

local function updateProfile(harness, player, mutate)
	local ok = harness.context.trainRuntime:updateProfile("Player_" .. tostring(player.UserId), mutate)
	assert(ok, "profile update failed")
end

local function grant(harness, player, amounts: { [string]: number })
	updateProfile(harness, player, function(profile)
		for id, amount in amounts do
			profile.resources[id] = (profile.resources[id] or 0) + amount
		end
	end)
end

local function clear(harness, player)
	harness:clearNotifications(player)
	harness:wait(0.25)
end

return function(t)
	t:test("instant recipe: first-craft XP, rank-up, side quest, idempotent requestId", function()
		local h = Harness.new({ players = { "Alice" } })
		local alice = h.players[1]
		grant(h, alice, { Sporange = 4, FibreDeMousse = 2 })
		local remotes = h.host:getService("ReplicatedStorage"):FindFirstChild("Remotes")
		local craftRemote = remotes:FindFirstChild("CraftRequest")
		t:isTrue(craftRemote ~= nil, "CraftRequest remote registered")

		clear(h, alice)
		local result = h.context.crafting.requestCraft(alice, "appat_sylve", "r1")
		t:isTrue(result.ok)
		local profile = profileOf(h, alice)
		t:equal(profile.items.baits.AppatDeSylve, 1)
		t:equal(profile.resources.Sporange, 2)
		t:equal(profile.resources.FibreDeMousse, 1)
		t:equal(profile.crafting.crafted.appat_sylve, true)
		t:equal(profile.quests.xp, 100, "first craft grants 100 XP")
		t:equal(profile.progression.rank, 2, "100 XP reaches rank 2")
		t:equal(profile.cosmetics.prismes, 5, "rank 2 grants 5 Prismes")
		t:equal(profile.quests.side.side_serre_convoi.state, "complete", "side quest hooked on craft")
		t:isTrue(hasNotification(h, alice, "Appât de Sylve ×1 préparé"))
		t:isTrue(hasNotification(h, alice, "+100 XP"))

		-- Same requestId: returns the stored receipt and consumes nothing.
		local replay = h.context.crafting.requestCraft(alice, "appat_sylve", "r1")
		t:isTrue(replay.ok)
		t:equal(profileOf(h, alice).resources.Sporange, 2, "replay consumes nothing")
		t:equal(profileOf(h, alice).items.baits.AppatDeSylve, 1)

		-- New requestId crafts again but no extra XP.
		local second = h.context.crafting.requestCraft(alice, "appat_sylve", "r2")
		t:isTrue(second.ok)
		profile = profileOf(h, alice)
		t:equal(profile.items.baits.AppatDeSylve, 2)
		t:equal(profile.resources.Sporange, 0)
		t:equal(profile.resources.FibreDeMousse, 0)
		t:equal(profile.quests.xp, 100, "already-known recipe gives no XP")

		-- Claim the side quest: Jardin blueprint + 50 XP.
		clear(h, alice)
		t:isTrue(h.context.quest.claim(alice, "side_serre_convoi"))
		profile = profileOf(h, alice)
		t:equal(profile.items.blueprints.Jardin, true)
		t:equal(profile.quests.side.side_serre_convoi.state, "claimed")
		t:equal(profile.quests.xp, 150)
		t:equal(profile.items.blueprints.Stockage, nil)

		-- Forged remote calls are rejected safely.
		clear(h, alice)
		craftRemote:FireServer(123, "x")
		t:isTrue(hasNotification(h, alice, "Recette inconnue."))
		clear(h, alice)
		craftRemote:FireServer("appat_sylve", 42)
		t:isTrue(hasNotification(h, alice, "Requête invalide."))
		clear(h, alice)
		local unknown = h.context.crafting.requestCraft(alice, "nope", "r3")
		t:isFalse(unknown.ok)
		t:equal(unknown.reason, "unknown_recipe")
	end)

	t:test("wagon craft is delayed, busy-locked, atomic and deduped", function()
		local h = Harness.new({ players = { "Alice" } })
		local alice = h.players[1]
		updateProfile(h, alice, function(profile)
			profile.items.blueprints.Stockage = true
		end)
		grant(h, alice, { BoisDeSylve = 50, FibreDeMousse = 20 })
		clear(h, alice)

		-- Missing blueprint: atomic, nothing consumed, no job started.
		local missing = h.context.crafting.requestCraft(alice, "wagon_laboratoire", "no1")
		t:isFalse(missing.ok)
		t:equal(missing.reason, "missing_blueprint")
		t:equal(profileOf(h, alice).resources.BoisDeSylve, 50)

		local started = h.context.crafting.requestCraft(alice, "wagon_stockage", "w1")
		t:isTrue(started.ok and started.pending == true)
		t:isTrue(h.context.crafting.getPending(alice) ~= nil)
		t:equal(profileOf(h, alice).resources.BoisDeSylve, 50, "ingredients consumed at completion only")

		local busy = h.context.crafting.requestCraft(alice, "wagon_stockage", "w2")
		t:isFalse(busy.ok)
		t:equal(busy.reason, "busy")
		t:equal(profileOf(h, alice).resources.BoisDeSylve, 50)

		h:advance(2.9)
		t:isTrue(profileOf(h, alice).wagons.stockage.owned == false, "still crafting before 3 s")
		h:advance(0.3)
		local profile = profileOf(h, alice)
		t:isTrue(profile.wagons.stockage.owned, "wagon built after 3 s")
		t:equal(profile.wagons.stockage.level, 1)
		t:equal(profile.resources.BoisDeSylve, 25)
		t:equal(profile.resources.FibreDeMousse, 10)
		t:deepEqual(profile.wagons.loadout, { "Maison", "Atelier", "Stockage" })
		t:equal(profile.quests.xp, 100)
		t:isTrue(h.context.crafting.getPending(alice) == nil)
		t:isTrue(hasNotification(h, alice, "Wagon Stockage construit"))

		-- Completed receipt replay does not rebuild or consume again.
		local replay = h.context.crafting.requestCraft(alice, "wagon_stockage", "w1")
		t:isTrue(replay.ok)
		t:equal(profileOf(h, alice).resources.BoisDeSylve, 25)
		local again = h.context.crafting.requestCraft(alice, "wagon_stockage", "w3")
		t:isFalse(again.ok)
		t:equal(again.reason, "already_owned")
		t:equal(profileOf(h, alice).resources.BoisDeSylve, 25)

		-- Wagon level upgrade also takes 3 s.
		grant(h, alice, { BoisDeSylve = 30, FibreDeMousse = 15 })
		local up = h.context.crafting.requestCraft(alice, "upgrade_stockage_2", "u1")
		t:isTrue(up.ok and up.pending == true)
		h:advance(3.1)
		profile = profileOf(h, alice)
		t:equal(profile.wagons.stockage.level, 2)
		t:equal(profile.quests.xp, 200, "first upgrade craft grants 100 XP")
		local nextLevel = h.context.crafting.requestCraft(alice, "upgrade_stockage_3", "u2")
		t:isFalse(nextLevel.ok, "N3 requires more Sève and Bois than granted")
		t:equal(nextLevel.reason, "missing_items")
	end)

	t:test("station requirement, forged requests and biome unlock rules", function()
		local h = Harness.new({ players = { "Alice" } })
		local alice = h.players[1]
		updateProfile(h, alice, function(profile)
			profile.items.cores.NoyauDeSylve = true
			profile.unlocks.tickets.BilletDesDunes = true
		end)
		grant(h, alice, { Sporange = 2, FibreDeMousse = 1 })
		local board = h.station:FindFirstChild("DepartureBoard")
		h:moveNear(alice, board)
		h:trigger(h:prompt(board), alice)
		h:advanceUntilPhase("Travel", 10)

		clear(h, alice)
		local craft = h.context.crafting.requestCraft(alice, "appat_sylve", "o1")
		t:isFalse(craft.ok)
		t:equal(craft.reason, "wrong_station")
		t:isTrue(hasNotification(h, alice, "Atelier accessible à quai uniquement"))
		t:equal(profileOf(h, alice).resources.Sporange, 2)
		local unlock = h.context.crafting.requestUnlock(alice, "Desert")
		t:isFalse(unlock.ok)
		t:equal(unlock.reason, "wrong_station")
		t:equal(profileOf(h, alice).unlocks.biomes.Desert, nil)
		t:equal(profileOf(h, alice).unlocks.tickets.BilletDesDunes, true)

		-- Back to the station: unlock consumes the ticket, keeps the core, grants 150 XP.
		h:advanceUntilPhase("Exploring", 20)
		local ret = h.island:FindFirstChild("ReturnBoard")
		h:moveNear(alice, ret)
		h:advance(0.3)
		h:trigger(h:prompt(ret), alice)
		h:advanceUntilPhase("Station", 25)
		clear(h, alice)
		local okUnlock = h.context.crafting.requestUnlock(alice, "Desert")
		t:isTrue(okUnlock.ok)
		local profile = profileOf(h, alice)
		t:equal(profile.unlocks.biomes.Desert, true)
		t:isNil(profile.unlocks.tickets.BilletDesDunes, "ticket consumed")
		t:equal(profile.items.cores.NoyauDeSylve, true, "core kept")
		t:equal(profile.quests.xp, 190, "150 unlock XP + 40 expedition XP")
		t:isTrue(hasNotification(h, alice, "Région débloquée : Désert de cristal ! (+150 XP)"))
		local repeatUnlock = h.context.crafting.requestUnlock(alice, "Desert")
		t:isFalse(repeatUnlock.ok)
		t:equal(repeatUnlock.reason, "already_unlocked")
		local badUnlock = h.context.crafting.requestUnlock(alice, "Atlantide")
		t:isFalse(badUnlock.ok)
		t:equal(badUnlock.reason, "unknown_biome")
	end)

	t:test("locomotive T1 craft completes line quest 6 and keeps cores", function()
		local h = Harness.new({ players = { "Alice" } })
		local alice = h.players[1]
		updateProfile(h, alice, function(profile)
			local line = profile.quests.line
			for _, id in
				{
					"foret_1_bienvenue",
					"foret_2_premiere_recolte",
					"foret_3_echo_a_bord",
					"foret_4_coffre_champignon",
					"foret_5_cle_de_la_sylve",
				}
			do
				line[id] = { state = "claimed", progress = 1 }
			end
			profile.items.cores.NoyauDeSylve = true
		end)
		grant(h, alice, { BoisDeSylve = 40, SeveCristalline = 15, Sporange = 10 })
		clear(h, alice)
		local started = h.context.crafting.requestCraft(alice, "upgrade_locomotive_t1", "t1")
		t:isTrue(started.ok and started.pending == true)
		h:advance(3.1)
		local profile = profileOf(h, alice)
		t:equal(profile.locomotive.tier, 1)
		t:equal(profile.items.cores.NoyauDeSylve, true, "core never consumed")
		t:equal(profile.quests.line.ligne_6_premier_convoi.state, "complete")
		t:equal(profile.quests.xp, 100, "first upgrade craft XP")
		clear(h, alice)
		t:isTrue(h.context.quest.claim(alice, "ligne_6_premier_convoi"))
		profile = profileOf(h, alice)
		t:equal(profile.cosmetics.owned.FanionDeLaSylve, true)
		t:equal(profile.appearance.decor.FanionDeLaSylve, true)
		t:equal(profile.quests.line.ligne_7_cap_dunes.state, "active")
		t:equal(profile.quests.xp, 250, "100 craft + 150 quest")
	end)
end
