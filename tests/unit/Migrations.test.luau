local Migrations = require("../../src/server/Data/Migrations")
local ProfileTemplate = require("../../src/server/Data/ProfileTemplate")

return function(t)
	t:test("nil data returns a fresh template copy at the current schema", function()
		local migrated = Migrations.migrate(nil, ProfileTemplate.new())
		t:deepEqual(migrated, ProfileTemplate.new())
		t:equal(Migrations.CURRENT_VERSION, 1)
	end)

	t:test("partial profiles get defaults, keep their data and keep unknown fields", function()
		local raw = {
			resources = { BoisDeSylve = 12, Sporange = -4 },
			items = { toolTier = 1, blueprints = { PlanStockage = true } },
			locomotive = { tier = 1 },
			wagons = {
				stockage = { owned = true, level = 0 },
				loadout = { "Maison", "Stockage" },
			},
			bestiary = { Sporrin = { discovered = true, tamed = true, chroma = false, count = 1 } },
			stats = { expeditions = 3 },
			legacyField = "kept",
		}
		local migrated = Migrations.migrate(raw, ProfileTemplate.new())
		t:equal(migrated.schema, 1)
		t:equal(migrated.resources.BoisDeSylve, 12)
		t:equal(migrated.resources.Sporange, 0, "negative resource clamped to 0")
		t:equal(migrated.resources.CoeurDeMagma, 0, "missing resource default")
		t:equal(migrated.items.toolTier, 1)
		t:isTrue(migrated.items.blueprints.PlanStockage == true, "open map content kept")
		t:equal(migrated.locomotive.tier, 1)
		t:isTrue(migrated.wagons.stockage.owned, "wagon ownership kept")
		t:equal(migrated.wagons.stockage.level, 1, "owned wagon level floored to 1")
		t:isTrue(
			migrated.wagons.maison.owned and migrated.wagons.maison.level == 1,
			"missing baseline wagons defaulted"
		)
		t:isFalse(migrated.wagons.jardin.owned)
		t:deepEqual(migrated.wagons.loadout, { "Maison", "Stockage" })
		t:equal(migrated.bestiary.Sporrin.tamed, true)
		t:equal(migrated.stats.expeditions, 3)
		t:equal(migrated.stats.chests, 0)
		t:equal(migrated.legacyField, "kept")
		t:deepEqual(migrated.garden.plots, ProfileTemplate.new().garden.plots)
	end)

	t:test("invalid types and values fall back to safe defaults", function()
		local raw = {
			schema = 1,
			resources = { BoisDeSylve = "beaucoup" },
			items = { toolTier = 9 },
			locomotive = { tier = 42 },
			wagons = {
				stockage = { owned = false, level = 3 },
				exposition = { owned = true, level = 0 },
				loadout = "Maison",
			},
			garden = {
				plots = {
					{ seedId = "Graine", readyExpedition = 2 },
					{ seedId = 7, readyExpedition = -3 },
					{},
					{},
					{ seedId = "Graine5", readyExpedition = 1 },
				},
			},
			cosmetics = { prismes = -10 },
			daily = { streak = -2 },
			appearance = "broken",
		}
		local migrated = Migrations.migrate(raw, ProfileTemplate.new())
		t:equal(migrated.resources.BoisDeSylve, 0)
		t:equal(migrated.items.toolTier, 2, "tool tier clamped to T2")
		t:equal(migrated.locomotive.tier, 5, "locomotive tier clamped to T5")
		t:equal(migrated.wagons.stockage.level, 0, "unowned wagon level reset to 0")
		t:isTrue(migrated.wagons.exposition.owned == true, "exposition owned kept")
		t:equal(migrated.wagons.exposition.level, 1, "owned wagon raised to level 1")
		t:deepEqual(migrated.wagons.loadout, { "Maison", "Atelier" }, "invalid loadout falls back to default")
		t:equal(#migrated.garden.plots, 5, "extra plots are preserved")
		t:equal(migrated.garden.plots[1].seedId, "Graine")
		t:equal(migrated.garden.plots[1].readyExpedition, 2)
		t:equal(migrated.garden.plots[2].seedId, "")
		t:equal(migrated.garden.plots[2].readyExpedition, 0)
		t:equal(migrated.garden.plots[5].seedId, "Graine5")
		t:deepEqual(migrated.appearance, ProfileTemplate.new().appearance)
		t:equal(migrated.cosmetics.prismes, 0)
		t:equal(migrated.daily.streak, 0)
	end)

	t:test("newer schema and non-table data are rejected instead of wiped", function()
		local okNewer, errNewer = pcall(Migrations.migrate, { schema = 2 }, ProfileTemplate.new())
		t:isFalse(okNewer, "a newer schema fails")
		t:isTrue(
			string.find(tostring(errNewer), "newer than supported schema 1", 1, true) ~= nil,
			"error names the schema"
		)

		local okBad, errBad = pcall(Migrations.migrate, "oops", ProfileTemplate.new())
		t:isFalse(okBad, "non-table data fails")
		t:isTrue(
			string.find(tostring(errBad), "must be a table or nil", 1, true) ~= nil,
			"error explains the expected input"
		)

		local okTemplate = pcall(Migrations.migrate, nil, nil)
		t:isFalse(okTemplate, "missing template fails")

		local okTarget = pcall(Migrations.migrate, {}, ProfileTemplate.new(), { targetVersion = 0 })
		t:isFalse(okTarget, "invalid target version fails")
	end)

	t:test("sequential migration steps run in order and can be skipped by schema", function()
		local steps = {
			[1] = function(profile)
				profile.stats.expeditions += 10
				profile.legacyBonus = 6
				return profile
			end,
			[2] = function(profile)
				profile.cosmetics.prismes = profile.stats.expeditions + profile.legacyBonus
				profile.legacyBonus = nil
				return profile
			end,
		}
		local migrated = Migrations.migrate({ schema = 1, stats = { expeditions = 2 } }, ProfileTemplate.new(), {
			steps = steps,
			targetVersion = 3,
		})
		t:equal(migrated.schema, 3)
		t:equal(migrated.stats.expeditions, 12, "step 1 applied to complete profile")
		t:equal(migrated.cosmetics.prismes, 18, "step 2 read the result of step 1")
		t:isNil(migrated.legacyBonus, "step 2 cleanup applied")

		local fromTwo = Migrations.migrate(
			{ schema = 2, stats = { expeditions = 5 }, legacyBonus = 1 },
			ProfileTemplate.new(),
			{
				steps = steps,
				targetVersion = 3,
			}
		)
		t:equal(fromTwo.schema, 3)
		t:equal(fromTwo.stats.expeditions, 5, "step 1 is skipped for a schema 2 profile")
		t:equal(fromTwo.cosmetics.prismes, 6, "step 2 still runs")

		local okMissing, errMissing = pcall(Migrations.migrate, { schema = 1 }, ProfileTemplate.new(), {
			steps = { [1] = steps[1] },
			targetVersion = 3,
		})
		t:isFalse(okMissing, "missing step fails")
		t:isTrue(
			string.find(tostring(errMissing), "missing migration step from schema 2 to 3", 1, true) ~= nil,
			"error names the missing step"
		)
	end)

	t:test("migrate does not mutate the template or the raw input", function()
		local template = ProfileTemplate.new()
		local snapshot = ProfileTemplate.new()
		local raw = { resources = { BoisDeSylve = 8 }, wagons = { loadout = { "Maison" } } }
		local migrated = Migrations.migrate(raw, template)
		migrated.resources.BoisDeSylve = 99
		migrated.wagons.loadout[1] = "Stockage"
		t:deepEqual(template, snapshot, "template untouched")
		t:equal(raw.resources.BoisDeSylve, 8, "raw input untouched")
		t:equal(raw.wagons.loadout[1], "Maison", "raw list untouched")
		t:equal(template.resources.BoisDeSylve, 0)
	end)
end
