local serde = require("@lune/serde")
local ProfileTemplate = require("../../src/server/Data/ProfileTemplate")

return function(t)
	t:test("new returns the complete v1 schema (GDD part 2 § 6.11)", function()
		local profile = ProfileTemplate.new()
		t:equal(profile.schema, 1)
		t:equal(#ProfileTemplate.RESOURCES, 20)
		local resourceCount = 0
		for _ in profile.resources do
			resourceCount += 1
		end
		t:equal(resourceCount, 20, "exactly 20 resources")
		for _, id in ProfileTemplate.RESOURCES do
			t:equal(profile.resources[id], 0, "zero default for " .. id)
		end

		t:deepEqual(profile.items, { toolTier = 0, baits = {}, seeds = {}, blueprints = {}, cores = {} })
		t:equal(profile.locomotive.tier, 0)

		t:equal(#ProfileTemplate.WAGON_IDS, 6)
		t:isTrue(profile.wagons.maison.owned == true and profile.wagons.maison.level == 1, "Maison owned at level 1")
		t:isTrue(profile.wagons.atelier.owned == true and profile.wagons.atelier.level == 1, "Atelier owned at level 1")
		for _, id in { "stockage", "laboratoire", "jardin", "exposition" } do
			t:isFalse(profile.wagons[id].owned, id .. " is locked at start")
			t:equal(profile.wagons[id].level, 0)
		end
		t:deepEqual(profile.wagons.loadout, { "Maison", "Atelier" })
		t:equal(ProfileTemplate.WAGON_NAMES.stockage, "Stockage")

		t:deepEqual(profile.appearance, { palettes = {}, patterns = {}, toppers = {}, decor = {} })
		t:deepEqual(profile.bestiary, {})
		t:isTrue(profile.unlocks.biomes.Foret == true, "Foret unlocked at start")
		t:equal(profile.secrets.Foret, false)
		t:deepEqual(profile.quests, { line = {}, side = {}, daily = { dayKey = "", entries = {} }, xp = 0 })
		t:deepEqual(profile.progression, { rank = 1, titles = {}, decorSlots = 0 })
		t:deepEqual(profile.crafting, { crafted = {} })
		t:deepEqual(profile.daily, { lastClaimKey = 0, lastClaimAt = 0, streak = 0 })

		t:equal(#profile.garden.plots, 4, "Jardin N1 has 4 plots")
		for _, plot in profile.garden.plots do
			t:equal(plot.seedId, "")
			t:equal(plot.readyExpedition, 0)
		end
		t:deepEqual(profile.exposition, { slots = {} })
		t:deepEqual(profile.cosmetics, { prismes = 0, owned = {}, title = "" })
		t:deepEqual(profile.social, { heartDay = "", heartTargets = {}, heartsReceived = 0 })
		t:deepEqual(profile.stats, { expeditions = 0, harvests = 0, tames = 0, chests = 0 })
	end)

	t:test("new returns isolated tables on every call", function()
		local first = ProfileTemplate.new()
		first.resources.BoisDeSylve = 9
		first.items.baits.AppatDeSylve = 2
		first.locomotive.tier = 3
		first.wagons.stockage.owned = true
		first.wagons.loadout[1] = "Stockage"
		first.bestiary.Sporrin = { discovered = true }
		first.garden.plots[1].seedId = "GraineDeSylve"
		first.stats.expeditions = 4
		table.insert(first.garden.plots, { seedId = "extra", readyExpedition = 1 })

		local second = ProfileTemplate.new()
		t:equal(second.resources.BoisDeSylve, 0)
		t:isNil(second.items.baits.AppatDeSylve)
		t:equal(second.locomotive.tier, 0)
		t:isFalse(second.wagons.stockage.owned)
		t:deepEqual(second.wagons.loadout, { "Maison", "Atelier" })
		t:isNil(second.bestiary.Sporrin)
		t:equal(second.garden.plots[1].seedId, "")
		t:equal(#second.garden.plots, 4)
		t:equal(second.stats.expeditions, 0)
	end)

	t:test("a fresh profile stays well under the 50 KB target", function()
		local encoded = serde.encode("json", ProfileTemplate.new())
		t:isTrue(#encoded < 50 * 1024, "profile JSON is under 50 KB (got " .. #encoded .. " bytes)")
		t:isTrue(#encoded > 200, "profile is not empty")
	end)
end
