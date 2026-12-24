-- Unit tests for the pure harvest and cargo rules, plus effective train speed.

local HarvestRules = require("../../src/shared/Game/HarvestRules")
local TrainRules = require("../../src/shared/Game/TrainRules")

local function profileWith(resources: { [string]: number }): any
	return { resources = resources }
end

local function near(actual: number, expected: number, tolerance: number?): boolean
	return math.abs(actual - expected) <= (tolerance or 0.001)
end

return function(t)
	t:test("yield applies the train tier bonus and the event multiplier", function()
		t:equal(HarvestRules.BASE_RESOURCE_YIELD, 10)
		t:equal(HarvestRules.computeYield(10, 0, 1), 10)
		t:equal(HarvestRules.computeYield(10, nil, nil), 10)
		t:equal(HarvestRules.computeYield(10, 10, 1), 11, "T1 +10 %")
		t:equal(HarvestRules.computeYield(10, 20, 1), 12, "T2 +20 %")
		t:equal(HarvestRules.computeYield(10, 30, 1), 13, "T3 +30 %")
		t:equal(HarvestRules.computeYield(10, 40, 1), 14, "T4 +40 %")
		t:equal(HarvestRules.computeYield(10, 50, 1), 15, "T5 +50 %")
		t:equal(HarvestRules.computeYield(10, 50, 2), 30, "event x2 on top of T5")
		t:equal(HarvestRules.computeYield(10, 0, 2), 20, "event x2 at T0")
		t:equal(HarvestRules.computeYield(10, 20, 4), 48, "two multipliers stack")

		-- Invalid inputs fall back to neutral values instead of producing NaN or negatives.
		t:equal(HarvestRules.computeYield(10, -25, 0), 10, "negative bonus and zero multiplier ignored")
		t:equal(HarvestRules.computeYield(10, 0 / 0, 0 / 0), 10, "NaN inputs ignored")
		t:equal(HarvestRules.computeYield(0, 50, 2), 0)
		t:equal(HarvestRules.computeYield(-5, 50, 2), 0)
		t:equal(HarvestRules.computeYield(0 / 0, 50, 2), 0)
	end)

	t:test("cargo adds resources up to capacity then loses the surplus", function()
		local profile = profileWith({ BoisDeSylve = 0, Sporange = 5, FibreDeMousse = 0 })
		t:equal(HarvestRules.totalCargo(profile), 5)

		local first = HarvestRules.addToCargo(profile, "BoisDeSylve", 10, 150)
		t:equal(first.added, 10)
		t:equal(first.lost, 0)
		t:equal(first.total, 15)
		t:isFalse(first.full)
		t:equal(profile.resources.BoisDeSylve, 10)
		t:equal(HarvestRules.totalCargo(profile), 15)

		local capped = HarvestRules.addToCargo(profile, "Sporange", 200, 150)
		t:equal(capped.added, 135, "only the 135 free units fit")
		t:equal(capped.lost, 65)
		t:equal(capped.total, 150)
		t:isTrue(capped.full)
		t:equal(profile.resources.Sporange, 140)
		t:equal(HarvestRules.totalCargo(profile), 150)

		-- A full cargo accepts nothing more.
		local full = HarvestRules.addToCargo(profile, "FibreDeMousse", 15, 150)
		t:equal(full.added, 0)
		t:equal(full.lost, 15)
		t:isTrue(full.full)
		t:equal(profile.resources.FibreDeMousse, 0)

		-- Unknown resource, zero amount and invalid capacity are handled safely.
		local unknown = HarvestRules.addToCargo(profile, "NoyauDeSylve", 7, 550)
		t:equal(unknown.added, 0)
		t:equal(unknown.lost, 7)
		t:isFalse(unknown.full)
		local zero = HarvestRules.addToCargo(profile, "BoisDeSylve", 0, 150)
		t:equal(zero.added, 0)
		t:equal(zero.lost, 0)
		local noCapacity = HarvestRules.addToCargo(profileWith({ BoisDeSylve = 0 }), "BoisDeSylve", 10, -5)
		t:equal(noCapacity.added, 0)
		t:equal(noCapacity.lost, 10)
		t:isTrue(noCapacity.full)
		local broken = HarvestRules.addToCargo(nil, "BoisDeSylve", 10, 150)
		t:equal(broken.added, 0)
		t:equal(HarvestRules.totalCargo(nil), 0)
	end)

	t:test("cargo capacity grows with the train tier and the Stockage wagon", function()
		local statsT0 = TrainRules.computeStats(TrainRules.defaultTrain())
		t:equal(statsT0.cargoCapacity, 150)
		t:equal(statsT0.yieldBonusPercent, 0)
		t:equal(statsT0.travelFactor, 1)

		local statsT3 = TrainRules.computeStats({
			tier = 3,
			wagons = { stockage = { owned = true, level = 2 } },
		})
		t:equal(statsT3.cargoCapacity, 150 + 120 + 140)
		t:equal(statsT3.yieldBonusPercent, 30)

		local statsT5 = TrainRules.computeStats({
			tier = 5,
			wagons = { stockage = { owned = true, level = 3 } },
		})
		t:equal(statsT5.cargoCapacity, 550, "cargo is capped at 550")
		t:equal(statsT5.yieldBonusPercent, 50)
	end)

	t:test("maillet tiers set hold times, T2 bonus every 3 hits and co-op veins yield x3", function()
		t:equal(HarvestRules.toolHoldSeconds(0), 1.2)
		t:equal(HarvestRules.toolHoldSeconds(1), 0.9)
		t:equal(HarvestRules.toolHoldSeconds(2), 0.7)
		t:equal(HarvestRules.toolHoldSeconds(nil), 1.2)
		t:equal(HarvestRules.toolHoldSeconds(-3), 1.2)
		t:equal(HarvestRules.toolHoldSeconds(99), 0.7)
		t:equal(HarvestRules.toolHoldSeconds(0 / 0), 1.2)

		t:equal(HarvestRules.mailletBonus(0, 3), 0)
		t:equal(HarvestRules.mailletBonus(1, 3), 0)
		t:equal(HarvestRules.mailletBonus(2, 1), 0)
		t:equal(HarvestRules.mailletBonus(2, 2), 0)
		t:equal(HarvestRules.mailletBonus(2, 3), 1)
		t:equal(HarvestRules.mailletBonus(2, 6), 1)
		t:equal(HarvestRules.mailletBonus(2, 0), 0)
		t:equal(HarvestRules.mailletBonus(2, nil), 0)
		t:equal(HarvestRules.mailletBonus(nil, 3), 0)

		t:equal(HarvestRules.COOP_VEIN_MULTIPLIER, 3)
		t:equal(HarvestRules.COOP_VEIN_MIN_PLAYERS, 2)
		t:equal(HarvestRules.COOP_VEIN_RADIUS, 8)
		local coopBase = HarvestRules.BASE_RESOURCE_YIELD * HarvestRules.COOP_VEIN_MULTIPLIER
		t:equal(HarvestRules.computeYield(coopBase, 0, 1), 30)
		t:equal(HarvestRules.computeYield(coopBase, 5, 1), 32, "2-player convoy +5 %")
	end)

	t:test("effectiveSpeed divides the base speed by the travel factor", function()
		t:equal(TrainRules.effectiveSpeed(60, 1), 60)
		t:equal(TrainRules.effectiveSpeed(60, 0.6), 100)
		t:isTrue(near(TrainRules.effectiveSpeed(60, 0.85), 60 / 0.85), "T2 +15 % speed")
		t:equal(TrainRules.effectiveSpeed(60, nil), 60, "missing factor falls back to base")
		t:equal(TrainRules.effectiveSpeed(60, 0), 60, "zero factor falls back to base")
		t:equal(TrainRules.effectiveSpeed(60, 0 / 0), 60, "NaN factor falls back to base")
		t:equal(TrainRules.effectiveSpeed(60, 0.01), 600, "factor clamped to 0.1")
		t:equal(TrainRules.effectiveSpeed(0, 1), 0)
		t:equal(TrainRules.effectiveSpeed(-10, 1), 0)
		t:isTrue(TrainRules.effectiveSpeed(60, 0.6) > 60, "T5 travels faster")
	end)
end
