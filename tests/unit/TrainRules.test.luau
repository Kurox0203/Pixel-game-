-- Unit tests for the pure train rules: tiers, loadout, stats, palette colors and car plan.

local TrainRules = require("../../src/shared/Game/TrainRules")

local function allOwned(extra: any?): any
	local wagons: any = {
		maison = { owned = true, level = 1 },
		atelier = { owned = true, level = 1 },
		stockage = { owned = true, level = 1 },
		laboratoire = { owned = true, level = 1 },
		jardin = { owned = true, level = 1 },
		exposition = { owned = true, level = 1 },
	}
	if extra ~= nil then
		for key, value in extra do
			wagons[key] = value
		end
	end
	return wagons
end

local FULL_LOADOUT = { "Maison", "Atelier", "Stockage", "Laboratoire", "Jardin", "Exposition" }

local function names(entries: { any }): { string }
	local result: { string } = {}
	for _, entry in entries do
		table.insert(result, entry.name)
	end
	return result
end

return function(t)
	t:test("tiers follow the GDD table (wagons, soute, rendement, trajet, colors)", function()
		t:equal(#TrainRules.TIERS, 6)
		local expected = {
			{ name = "Vapeur de Bois", maxWagons = 3, cargo = 0, yield = 0, travel = 1 },
			{ name = "Charbon Vif", maxWagons = 4, cargo = 40, yield = 10, travel = 0.9 },
			{ name = "Éclat d'Ambre", maxWagons = 5, cargo = 80, yield = 20, travel = 0.85 },
			{ name = "Souffle de Givre", maxWagons = 6, cargo = 120, yield = 30, travel = 0.8 },
			{ name = "Aile d'Éther", maxWagons = 6, cargo = 160, yield = 40, travel = 0.65 },
			{ name = "Block Express Originel", maxWagons = 6, cargo = 200, yield = 50, travel = 0.6 },
		}
		local seenColors: { [string]: boolean } = {}
		for index, want in expected do
			local def = TrainRules.getTier(index - 1)
			t:equal(def.tier, index - 1)
			t:equal(def.name, want.name)
			t:equal(def.maxWagons, want.maxWagons)
			t:equal(def.cargoBonus, want.cargo)
			t:equal(def.yieldBonusPercent, want.yield)
			t:equal(def.travelFactor, want.travel)
			for _, channel in { "color", "accent" } do
				local color = def[channel]
				for _, value in { color.r, color.g, color.b } do
					t:isTrue(type(value) == "number" and value >= 0 and value <= 255)
				end
				local key = string.format("%s:%d,%d,%d", channel, color.r, color.g, color.b)
				t:isFalse(seenColors[key] == true, "tier colors are distinct: " .. key)
				seenColors[key] = true
			end
		end
		t:equal(TrainRules.getTier(99).tier, 5)
		t:equal(TrainRules.getTier(-4).tier, 0)
		t:equal(TrainRules.getTier("bad").tier, 0)
		t:equal(TrainRules.getTier(0 / 0).tier, 0)
		t:equal(TrainRules.normalizeTier(2.9), 2)
		t:equal(#TrainRules.WAGONS, 6)
	end)

	t:test("default train is tier 0 with Maison and Atelier", function()
		local stats = TrainRules.computeStats(nil)
		t:equal(stats.tier, 0)
		t:equal(stats.tierName, "Vapeur de Bois")
		t:equal(stats.maxWagons, 3)
		t:equal(stats.wagonCount, 2)
		t:equal(stats.cargoBonus, 0)
		t:equal(stats.cargoCapacity, 150)
		t:equal(stats.yieldBonusPercent, 0)
		t:equal(stats.travelFactor, 1)
		t:deepEqual(names(TrainRules.resolveLoadout(nil)), { "Maison", "Atelier" })
	end)

	t:test("loadout resolution keeps owned wagons in order and respects the tier limit", function()
		local all = { tier = 0, loadout = FULL_LOADOUT, wagons = allOwned() }
		t:deepEqual(names(TrainRules.resolveLoadout(all)), { "Maison", "Atelier", "Stockage" }, "T0 caps at 3 wagons")

		local tier5 = { tier = 5, loadout = FULL_LOADOUT, wagons = allOwned() }
		t:deepEqual(names(TrainRules.resolveLoadout(tier5)), FULL_LOADOUT, "T5 allows 6 wagons")

		local filtered = {
			tier = 3,
			loadout = { "Stockage", "Stockage", "Inconnu", "Jardin", "Exposition", "Laboratoire", "Atelier" },
			wagons = allOwned({
				jardin = { owned = false, level = 0 },
				laboratoire = { owned = true, level = 9 },
				atelier = { owned = true, level = -2 },
			}),
		}
		local resolved = TrainRules.resolveLoadout(filtered)
		t:deepEqual(names(resolved), { "Stockage", "Exposition", "Laboratoire", "Atelier" })
		t:equal(resolved[1].id, "stockage")
		t:equal(resolved[3].level, 3, "levels clamp to 1..3")
		t:equal(resolved[4].level, 1)

		local lowercase = { tier = 1, loadout = { "stockage", "ATELIER" }, wagons = allOwned() }
		t:deepEqual(names(TrainRules.resolveLoadout(lowercase)), { "Stockage", "Atelier" })

		local nothingValid =
			{ tier = 2, loadout = { "Jardin", "Inconnu" }, wagons = allOwned({ jardin = { owned = false } }) }
		t:deepEqual(
			names(TrainRules.resolveLoadout(nothingValid)),
			{ "Maison", "Atelier", "Stockage", "Laboratoire", "Exposition" },
			"falls back to owned wagons up to the tier limit"
		)

		local onlyStockage = {
			tier = 2,
			loadout = {},
			wagons = { maison = { owned = false }, atelier = { owned = false }, stockage = { owned = true, level = 2 } },
		}
		local fallback = TrainRules.resolveLoadout(onlyStockage)
		t:deepEqual(names(fallback), { "Stockage" })
		t:equal(fallback[1].level, 2)

		local noWagons = TrainRules.resolveLoadout({ tier = 2, loadout = { "Maison" }, wagons = {} })
		t:deepEqual(names(noWagons), { "Maison" }, "never an empty train")
	end)

	t:test("cargo capacity combines base, tier and Stockage level (max 550)", function()
		local function cargo(tier: number, stockage: any): number
			return TrainRules.computeStats({
				tier = tier,
				loadout = { "Maison", "Atelier" },
				wagons = allOwned({ stockage = stockage }),
			}).cargoCapacity
		end
		t:equal(cargo(0, { owned = false, level = 0 }), 150)
		t:equal(cargo(0, { owned = true, level = 1 }), 230)
		t:equal(cargo(1, { owned = false, level = 0 }), 190)
		t:equal(cargo(2, { owned = true, level = 2 }), 150 + 80 + 140)
		t:equal(cargo(3, { owned = true, level = 3 }), 150 + 120 + 200)
		t:equal(cargo(5, { owned = true, level = 3 }), 550)
		t:equal(cargo(4, { owned = true, level = 7 }), 150 + 160 + 200, "level clamps to 3")
		t:equal(cargo(5, { owned = false, level = 3 }), 350, "unowned Stockage gives no bonus")
		local stats = TrainRules.computeStats({
			tier = 2,
			wagons = allOwned({ stockage = { owned = true, level = 2 } }),
		})
		t:equal(stats.cargoBonus, 80 + 140)
		t:equal(stats.yieldBonusPercent, 20)
		t:equal(stats.travelFactor, 0.85)
		t:equal(TrainRules.computeStats({ tier = "x" }).tier, 0)
	end)

	t:test("palette overrides are sanitized and defaults are returned as fresh copies", function()
		local base = TrainRules.carPlan({ tier = 0, loadout = { "Maison" }, wagons = allOwned() })[1].palette
		t:deepEqual(base.primary, { r = 166, g = 128, b = 88 })
		t:deepEqual(base.secondary, { r = 212, g = 122, b = 92 })
		t:deepEqual(base.accent, { r = 240, g = 196, b = 110 })
		base.primary.r = 1
		local again = TrainRules.carPlan({ tier = 0, loadout = { "Maison" }, wagons = allOwned() })[1].palette
		t:equal(again.primary.r, 166, "palette tables are copied")

		local custom = {
			tier = 0,
			loadout = { "Maison", "Atelier" },
			wagons = allOwned(),
			appearance = {
				palettes = {
					Maison = { secondary = { r = 10, g = 20, b = 30 }, accent = { r = -5, g = 999, b = "bad" } },
					atelier = { primary = { r = 12.6, g = 20.4, b = 30.5 } },
				},
			},
		}
		local plan = TrainRules.carPlan(custom)
		t:deepEqual(plan[1].palette.secondary, { r = 10, g = 20, b = 30 })
		t:deepEqual(plan[1].palette.accent, { r = 240, g = 196, b = 110 }, "invalid accent falls back")
		t:deepEqual(plan[1].palette.primary, { r = 166, g = 128, b = 88 }, "missing channel falls back")
		t:deepEqual(plan[2].palette.primary, { r = 13, g = 20, b = 31 }, "id lookup and rounding")
		t:deepEqual(plan[2].palette.secondary, { r = 190, g = 112, b = 86 })

		local clamped = TrainRules.carPlan({
			tier = 0,
			loadout = { "Maison" },
			wagons = allOwned(),
			appearance = { palettes = { Maison = { secondary = { r = -5, g = 999, b = math.huge } } } },
		})
		t:deepEqual(clamped[1].palette.secondary, { r = 0, g = 255, b = 255 })
	end)

	t:test("car plan lays out up to 6 cars behind the locomotive (7 vehicles)", function()
		local defaultPlan = TrainRules.carPlan(nil)
		t:equal(#defaultPlan, 2)
		t:equal(defaultPlan[1].wagonId, "maison")
		t:equal(defaultPlan[1].z, -19.5)
		t:equal(defaultPlan[2].wagonId, "atelier")
		t:equal(defaultPlan[2].z, -32.5)
		t:equal(defaultPlan[2].length, 13)
		t:equal(defaultPlan[2].index, 2)

		local full = TrainRules.carPlan({ tier = 5, loadout = FULL_LOADOUT, wagons = allOwned() })
		t:equal(#full, 6)
		t:equal(TrainRules.MAX_WAGONS + 1, 7, "locomotive + 6 cars")
		t:equal(full[6].wagonId, "exposition")
		t:equal(full[6].z, -19.5 - 5 * 13)
		for index, entry in full do
			t:equal(entry.index, index)
			t:equal(entry.z, -19.5 - (index - 1) * 13)
		end

		local capped = TrainRules.carPlan({ tier = 2, loadout = FULL_LOADOUT, wagons = allOwned() })
		t:equal(#capped, 5, "tier 2 caps at 5 cars")
		local ids = {}
		for _, entry in capped do
			table.insert(ids, entry.wagonId)
			t:isTrue(entry.palette.primary ~= nil and entry.palette.secondary ~= nil and entry.palette.accent ~= nil)
		end
		t:deepEqual(ids, { "maison", "atelier", "stockage", "laboratoire", "jardin" })
	end)
end
