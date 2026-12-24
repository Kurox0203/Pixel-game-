-- Unit tests for pure crafting & unlock rules (phase 6): RecipeDefs, CraftRules validation and
-- atomic apply, upgrades, baits, tickets, decorations, UnlockRules and views.

local RecipeDefs = require("../../src/shared/Config/RecipeDefs")
local CraftRules = require("../../src/shared/Game/CraftRules")
local UnlockRules = require("../../src/shared/Game/UnlockRules")
local ProfileTemplate = require("../../src/server/Data/ProfileTemplate")

local function grant(profile, amounts: { [string]: number })
	for id, amount in amounts do
		profile.resources[id] = (profile.resources[id] or 0) + amount
	end
end

return function(t)
	t:test("RecipeDefs covers wagons, tools, tickets, baits, decorations and 14 upgrades", function()
		local counts: { [string]: number } = {}
		for _, recipe in RecipeDefs.ALL do
			counts[recipe.category] = (counts[recipe.category] or 0) + 1
			t:equal(RecipeDefs.get(recipe.id), recipe)
			t:isTrue(#recipe.ingredients >= 2, recipe.id .. " has ingredients")
			t:isTrue(recipe.duration == 0 or recipe.duration == 3, "duration is instant or 3 s")
		end
		t:equal(counts.wagon, 4)
		t:equal(counts.outil, 2)
		t:equal(counts.billet, 4)
		t:equal(counts.appat, 7)
		t:equal(counts.decoration, 3)
		t:equal(counts.upgrade, 14)
		t:equal(#RecipeDefs.tabs(), 2)
		t:equal(RecipeDefs.itemName("BoisDeSylve"), "Bois de Sylve")
		t:isNil(RecipeDefs.get("nope"))
	end)

	t:test("crafting a wagon checks blueprint, station and ingredients atomically", function()
		local profile = ProfileTemplate.new()
		local recipe = RecipeDefs.get("wagon_stockage")
		local check = CraftRules.check(profile, recipe, { stationOpen = true }, RecipeDefs.itemName)
		t:isFalse(check.ok)
		t:equal(check.reason, "missing_blueprint")
		t:equal(CraftRules.reasonText("missing_blueprint"), "Plan requis")

		profile.items.blueprints.Stockage = true
		grant(profile, { BoisDeSylve = 20, FibreDeMousse = 10 })
		check = CraftRules.check(profile, recipe, { stationOpen = true }, RecipeDefs.itemName)
		t:isFalse(check.ok)
		t:equal(check.reason, "missing_items")
		t:equal(#check.missing, 1)
		t:equal(check.missing[1], "Bois de Sylve")
		local failed = CraftRules.apply(profile, recipe, { stationOpen = true }, RecipeDefs.itemName)
		t:isFalse(failed.ok)
		t:equal(profile.resources.BoisDeSylve, 20, "failed craft consumes nothing")
		t:equal(profile.resources.FibreDeMousse, 10)

		profile.resources.BoisDeSylve = 25
		failed = CraftRules.apply(profile, recipe, { stationOpen = false }, RecipeDefs.itemName)
		t:isFalse(failed.ok)
		t:equal(failed.reason, "wrong_station")
		t:equal(profile.resources.BoisDeSylve, 25, "wrong station consumes nothing")

		local applied = CraftRules.apply(profile, recipe, { stationOpen = true, loadoutLimit = 3 }, RecipeDefs.itemName)
		t:isTrue(applied.ok)
		t:isTrue(applied.firstCraft)
		t:equal(profile.resources.BoisDeSylve, 0)
		t:equal(profile.resources.FibreDeMousse, 0)
		t:equal(profile.wagons.stockage.owned, true)
		t:equal(profile.wagons.stockage.level, 1)
		t:deepEqual(profile.wagons.loadout, { "Maison", "Atelier", "Stockage" })
		t:equal(profile.crafting.crafted.wagon_stockage, true)

		grant(profile, { BoisDeSylve = 25, FibreDeMousse = 10 })
		local again = CraftRules.apply(profile, recipe, { stationOpen = true }, RecipeDefs.itemName)
		t:isFalse(again.ok)
		t:equal(again.reason, "already_owned")
		t:equal(profile.resources.BoisDeSylve, 25, "already owned consumes nothing")
	end)

	t:test("upgrades enforce previous tier, cores, wagon levels and tools", function()
		local profile = ProfileTemplate.new()
		local t1 = RecipeDefs.get("upgrade_locomotive_t1")
		grant(profile, {
			BoisDeSylve = 100,
			FibreDeMousse = 100,
			SeveCristalline = 50,
			Sporange = 50,
			EclatDAmbre = 100,
			SableDeVerre = 50,
			CoeurDeSoleil = 20,
		})
		t:equal(CraftRules.check(profile, t1, { stationOpen = true }).reason, "missing_core")
		profile.items.cores.NoyauDeSylve = true
		t:isTrue(CraftRules.apply(profile, t1, { stationOpen = true }).ok)
		t:equal(profile.locomotive.tier, 1)
		t:equal(CraftRules.check(profile, t1, { stationOpen = true }).reason, "already_owned")

		local t2 = RecipeDefs.get("upgrade_locomotive_t2")
		t:equal(CraftRules.check(profile, t2, { stationOpen = true }).reason, "missing_core")
		profile.items.cores.NoyauDAmbre = true
		t:isTrue(CraftRules.apply(profile, t2, { stationOpen = true }).ok)
		t:equal(profile.locomotive.tier, 2)

		local t4 = RecipeDefs.get("upgrade_locomotive_t4")
		profile.items.cores.NoyauDEther = true
		t:equal(CraftRules.check(profile, t4, { stationOpen = true }).reason, "needs_previous")

		local stock2 = RecipeDefs.get("upgrade_stockage_2")
		t:equal(CraftRules.check(profile, stock2, { stationOpen = true }).reason, "missing_wagon")
		profile.wagons.stockage.owned = true
		profile.wagons.stockage.level = 1
		t:isTrue(CraftRules.apply(profile, stock2, { stationOpen = true }).ok)
		t:equal(profile.wagons.stockage.level, 2)
		local stock3 = RecipeDefs.get("upgrade_stockage_3")
		t:isTrue(CraftRules.apply(profile, stock3, { stationOpen = true }).ok)
		t:equal(profile.wagons.stockage.level, 3)

		local tool2 = RecipeDefs.get("outil_maillet_prismatique")
		grant(profile, { EtherLeger = 20, EclatDAurore = 15, EclatDEtoile = 3 })
		t:equal(CraftRules.check(profile, tool2, { stationOpen = true }).reason, "tool_too_low")
		profile.items.toolTier = 1
		t:equal(CraftRules.check(profile, tool2, { stationOpen = true }).reason, "tier_too_low")
		profile.locomotive.tier = 3
		t:isTrue(CraftRules.apply(profile, tool2, { stationOpen = true }).ok)
		t:equal(profile.items.toolTier, 2)
	end)

	t:test("billets, baits and decorations apply their outputs and consume item sources", function()
		local profile = ProfileTemplate.new()
		local billet = RecipeDefs.get("billet_dunes")
		grant(profile, { BoisDeSylve = 25, Sporange = 15, FibreDeMousse = 10 })
		t:equal(CraftRules.check(profile, billet, { stationOpen = true }).reason, "missing_core")
		profile.items.cores.NoyauDeSylve = true
		local ok = CraftRules.apply(profile, billet, { stationOpen = true })
		t:isTrue(ok.ok)
		t:isTrue(profile.unlocks.tickets.BilletDesDunes == true)
		t:equal(profile.items.cores.NoyauDeSylve, true, "core is never consumed")
		t:equal(CraftRules.apply(profile, billet, { stationOpen = true }).reason, "already_owned")

		grant(profile, { Sporange = 10, FibreDeMousse = 5 })
		local baitResult = CraftRules.apply(profile, RecipeDefs.get("appat_sylve"), { stationOpen = true })
		t:isTrue(baitResult.ok)
		t:equal(profile.items.baits.AppatDeSylve, 1)
		t:equal(profile.resources.Sporange, 8, "2 Sporange consumed")
		t:equal(profile.resources.FibreDeMousse, 4, "1 Fibre consumed")

		local royal = RecipeDefs.get("appat_royal_sylve")
		grant(profile, { SeveCristalline = 1 })
		profile.items.baits.AppatDeSylve = 2
		t:equal(CraftRules.check(profile, royal, { stationOpen = true }).reason, "missing_wagon")
		profile.wagons.laboratoire.owned = true
		t:equal(CraftRules.check(profile, royal, { stationOpen = true }).reason, "missing_items")
		profile.items.baits.AppatDeSylve = 3
		t:isTrue(CraftRules.apply(profile, royal, { stationOpen = true }).ok)
		t:equal(profile.items.baits.AppatDeSylve, 0, "3 baits consumed")
		t:equal(profile.items.baits.AppatRoyalDeSylve, 1)

		profile.resources.BoisDeSylve = 10
		profile.resources.FibreDeMousse = 5
		t:isTrue(CraftRules.apply(profile, RecipeDefs.get("decor_lanterne"), { stationOpen = true }).ok)
		t:equal(profile.cosmetics.owned.LanterneDeGare, true)
		t:equal(profile.appearance.decor.LanterneDeGare, true)
		t:equal(profile.items.baits.AppatRoyalDeSylve, 1, "bait outputs accumulate")
	end)

	t:test("CraftRules.view exposes reasons, buttons and ordered ingredients", function()
		local profile = ProfileTemplate.new()
		local view = CraftRules.view(profile, RecipeDefs.ALL, { stationOpen = true }, RecipeDefs.itemName)
		t:equal(#view, #RecipeDefs.ALL)
		local first = view[1]
		t:equal(first.id, "wagon_stockage")
		t:equal(first.tab, "atelier")
		t:equal(first.buttonText, "Fabriquer")
		t:equal(first.reasonText, "Plan requis")
		t:isTrue(#first.ingredients == 2)
		t:equal(first.ingredients[1].label, "Bois de Sylve")
		local upgrade
		for _, entry in view do
			if entry.tab == "upgrades" then
				upgrade = entry
				break
			end
		end
		t:isTrue(upgrade ~= nil and upgrade.buttonText == "Améliorer")
		local closed = CraftRules.view(profile, { RecipeDefs.get("wagon_stockage") }, { stationOpen = false })
		t:equal(closed[1].reason, "wrong_station")
	end)

	t:test("UnlockRules consumes the ticket, keeps the core and returns a view", function()
		local profile = ProfileTemplate.new()
		profile.unlocks.tickets.BilletDesDunes = true
		local ok, reason = UnlockRules.check(profile, "Desert")
		t:isFalse(ok)
		t:equal(reason, "missing_core")
		profile.items.cores.NoyauDeSylve = true
		local result = UnlockRules.unlock(profile, "Desert")
		t:isTrue(result.ok)
		t:equal(profile.unlocks.biomes.Desert, true)
		t:isNil(profile.unlocks.tickets.BilletDesDunes, "ticket consumed")
		t:equal(profile.items.cores.NoyauDeSylve, true, "core kept")
		t:equal(UnlockRules.check(profile, "Desert"), false)
		t:equal(select(2, UnlockRules.check(profile, "Desert")), "already_unlocked")
		t:isTrue(UnlockRules.isUnlocked(profile, "Foret"))
		t:equal(UnlockRules.check(profile, "Atlantide"), false)
		t:equal(select(2, UnlockRules.check(profile, "Atlantide")), "unknown_biome")
		local view = UnlockRules.view(profile)
		t:equal(#view, 4)
		t:equal(view[1].unlocked, true)
		t:equal(view[1].buttonText, "Débloqué")
		t:equal(view[2].canUnlock, false)
		t:equal(view[2].coreId, "NoyauDAmbre")
	end)
end
