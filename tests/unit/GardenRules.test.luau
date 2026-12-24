-- Unit tests for pure garden rules (phase 6): Jardin unlock, 4/5/6 plots, seed planting,
-- next-expedition growth, harvest rewards and view states.

local GardenRules = require("../../src/shared/Game/GardenRules")
local ProfileTemplate = require("../../src/server/Data/ProfileTemplate")

return function(t)
	t:test("garden requires the Jardin wagon and grows from 4 to 6 plots", function()
		local profile = ProfileTemplate.new()
		t:equal(GardenRules.maxPlots(profile), 0)
		local ok, reason = GardenRules.canPlant(profile, 1, "GraineDeSylve", true)
		t:isFalse(ok)
		t:equal(reason, "no_wagon")
		local view = GardenRules.view(profile, true)
		t:isFalse(view.hasWagon)
		t:equal(view.plots[1].status, "locked")

		profile.wagons.jardin.owned = true
		profile.wagons.jardin.level = 1
		t:equal(GardenRules.maxPlots(profile), 4)
		profile.wagons.jardin.level = 2
		t:equal(GardenRules.maxPlots(profile), 5)
		profile.wagons.jardin.level = 3
		t:equal(GardenRules.maxPlots(profile), 6)
		t:equal(GardenRules.seedDef("GraineDeSylve").resourceId, "BoisDeSylve")
		t:isNil(GardenRules.seedDef("nope"))
	end)

	t:test("plant consumes one seed, needs the station and grows after the next expedition", function()
		local profile = ProfileTemplate.new()
		profile.wagons.jardin.owned = true
		profile.wagons.jardin.level = 1
		profile.items.seeds.GraineDeSylve = true
		profile.items.seeds.GraineDAmbre = 2

		local ok, reason = GardenRules.canPlant(profile, 1, "GraineDeSylve", false)
		t:isFalse(ok)
		t:equal(reason, "wrong_station")
		t:equal(GardenRules.canPlant(profile, 5, "GraineDeSylve", true), false)
		t:equal(select(2, GardenRules.canPlant(profile, 5, "GraineDeSylve", true)), "invalid_plot")
		t:equal(select(2, GardenRules.canPlant(profile, 1, "GraineDeBraise", true)), "missing_seed")
		t:equal(select(2, GardenRules.canPlant(profile, 1, "Inconnue", true)), "unknown_seed")

		local planted = GardenRules.plant(profile, 1, "GraineDeSylve", true)
		t:isTrue(planted.ok)
		t:equal(planted.readyExpedition, 1)
		t:isNil(profile.items.seeds.GraineDeSylve, "boolean seed consumed")
		t:equal(GardenRules.seedCount(profile.items.seeds.GraineDAmbre), 2)
		t:equal(select(2, GardenRules.canPlant(profile, 1, "GraineDAmbre", true)), "plot_occupied")

		local view = GardenRules.view(profile, true)
		t:equal(view.plots[1].status, "growing")
		t:isFalse(view.plots[1].canHarvest)
		t:equal(view.plots[1].seedName, "Graine de Sylve")

		local harvest, harvestReason = GardenRules.canHarvest(profile, 1, true)
		t:isFalse(harvest)
		t:equal(harvestReason, "not_ready")

		-- Ready after the next completed expedition (expeditions >= start + 1).
		profile.stats.expeditions = 1
		t:equal(select(2, GardenRules.canHarvest(profile, 1, false)), "wrong_station")
		view = GardenRules.view(profile, true)
		t:equal(view.plots[1].status, "ready")
		t:isTrue(view.plots[1].canHarvest)
		t:isFalse(GardenRules.view(profile, false).plots[1].canHarvest, "harvest needs station")

		local before = profile.resources.BoisDeSylve
		local result = GardenRules.harvest(profile, 1, true)
		t:isTrue(result.ok)
		t:equal(result.resourceId, "BoisDeSylve")
		t:equal(result.amount, 6)
		t:equal(profile.resources.BoisDeSylve, before + 6)
		t:equal(GardenRules.seedCount(profile.items.seeds.GraineDeSylve), 2)
		t:equal(GardenRules.view(profile, true).plots[1].status, "empty")
		t:equal(select(2, GardenRules.canHarvest(profile, 1, true)), "empty")

		-- Counted seed: planting Graine d'Ambre keeps one and harvests Éclat d'Ambre ×6.
		local plantedAmbre = GardenRules.plant(profile, 2, "GraineDAmbre", true)
		t:isTrue(plantedAmbre.ok)
		t:equal(GardenRules.seedCount(profile.items.seeds.GraineDAmbre), 1)
		profile.stats.expeditions = 3
		local harvestAmbre = GardenRules.harvest(profile, 2, true)
		t:isTrue(harvestAmbre.ok)
		t:equal(harvestAmbre.resourceId, "EclatDAmbre")
		t:equal(profile.resources.EclatDAmbre, 6)
		t:equal(GardenRules.seedCount(profile.items.seeds.GraineDAmbre), 1)
		t:equal(GardenRules.seedCount(profile.items.seeds.GraineDeSylve), 4)
		t:equal(GardenRules.seedsView(profile)[1].id, "GraineDeSylve")
	end)

	t:test("view exposes locked, empty and ready states plus seed counts", function()
		local profile = ProfileTemplate.new()
		profile.wagons.jardin.owned = true
		profile.wagons.jardin.level = 2
		profile.items.seeds.GraineDeSylve = 3
		local view = GardenRules.view(profile, false)
		t:equal(view.maxPlots, 5)
		t:isTrue(view.hasWagon)
		t:equal(view.wagonLevel, 2)
		t:equal(view.atStation, false)
		t:equal(#view.plots, 6)
		t:equal(view.plots[1].status, "empty")
		t:isFalse(view.plots[1].canPlant, "planting needs station")
		t:equal(view.plots[5].status, "empty")
		t:equal(view.plots[6].status, "locked")
		t:equal(view.seeds[1].id, "GraineDeSylve")
		t:equal(view.seeds[1].count, 3)
		t:equal(GardenRules.view(profile, true).plots[1].canPlant, true)
	end)
end
