-- Unit tests for the pure chest loot rules (Forêt table): deterministic rolls, ranges, rare
-- chance, guaranteed first-time blueprint/seed and summary text.

local LootRules = require("../../src/shared/Game/LootRules")

local function resourceTotal(loot): number
	local total = 0
	for _, amount in loot.resources do
		total += amount
	end
	return total
end

local function commonTotal(loot): number
	return loot.resources.BoisDeSylve + loot.resources.Sporange + loot.resources.FibreDeMousse
end

local function contains(text: string, fragment: string): boolean
	return string.find(text, fragment, 1, true) ~= nil
end

return function(t)
	t:test("loot roll is deterministic for a given kind and seed", function()
		local first = LootRules.roll("path", 12345, { hasBlueprint = false, hasSeed = false })
		local second = LootRules.roll("path", 12345, { hasBlueprint = false, hasSeed = false })
		t:deepEqual(first, second, "same seed gives the same loot")

		local different = false
		for seed = 1, 25 do
			local a = LootRules.roll("path", seed, {})
			local b = LootRules.roll("path", seed + 50, {})
			if a.commonTotal ~= b.commonTotal or a.baits ~= b.baits or a.rare ~= b.rare then
				different = true
				break
			end
		end
		t:isTrue(different, "different seeds vary the roll")
		t:equal(LootRules.roll("path", 0 / 0, {}).kind, "path", "NaN seed is handled")
		t:equal(LootRules.roll("unknown", 1, {}).kind, "path", "unknown chest kind falls back to path")
	end)

	t:test("Forêt loot ranges: 25-35 common resources, 1-2 baits, rare chance 75 %", function()
		local rareCount = 0
		local sawRare, sawNoRare = false, false
		for seed = 1, 1000 do
			local loot = LootRules.roll("path", seed, { hasBlueprint = true, hasSeed = true })
			t:equal(loot.kind, "path")
			t:isTrue(loot.commonTotal >= 25 and loot.commonTotal <= 35, "common total in 25..35")
			t:equal(
				loot.resources.BoisDeSylve + loot.resources.Sporange + loot.resources.FibreDeMousse,
				loot.commonTotal
			)
			t:isTrue(
				loot.resources.BoisDeSylve > 0 and loot.resources.Sporange > 0 and loot.resources.FibreDeMousse > 0
			)
			t:isTrue(loot.baits >= 1 and loot.baits <= 2, "1 or 2 baits")
			if loot.rare then
				rareCount += 1
				sawRare = true
				t:equal(loot.resources.SeveCristalline, 1, "one rare resource")
				t:equal(resourceTotal(loot), loot.commonTotal + 1)
			else
				sawNoRare = true
				t:isNil(loot.resources.SeveCristalline, "no rare when the roll fails")
				t:equal(resourceTotal(loot), loot.commonTotal)
			end
		end
		t:isTrue(sawRare and sawNoRare, "both rare and non-rare outcomes occur")
		t:isTrue(rareCount > 680 and rareCount < 820, string.format("rare chance near 75 %% (got %d/1000)", rareCount))
	end)

	t:test("guaranteed first-time rewards: path blueprint, hidden seed", function()
		local pathFirst = LootRules.roll("path", 7, { hasBlueprint = false, hasSeed = false })
		t:equal(pathFirst.blueprint, "Stockage", "Plan du Wagon Stockage guaranteed first time")
		t:isNil(pathFirst.seedItem)
		t:isTrue(contains(pathFirst.summary, "Plan du Wagon Stockage"))
		t:isTrue(contains(pathFirst.summary, "Bois de Sylve +"))
		t:isTrue(contains(pathFirst.summary, "Appât de Sylve ×"))

		local pathAgain = LootRules.roll("path", 7, { hasBlueprint = true, hasSeed = false })
		t:isNil(pathAgain.blueprint, "no blueprint once owned")
		t:isFalse(contains(pathAgain.summary, "Plan du Wagon Stockage"))
		t:equal(commonTotal(pathAgain), commonTotal(pathFirst), "seed sequence unchanged by ownership flags")

		local hiddenFirst = LootRules.roll("hidden", 9, { hasBlueprint = false, hasSeed = false })
		t:equal(hiddenFirst.kind, "hidden")
		t:equal(hiddenFirst.seedItem, "GraineDeSylve", "Graine de Sylve guaranteed first time")
		t:isNil(hiddenFirst.blueprint, "hidden chest never gives the path blueprint")
		t:isTrue(contains(hiddenFirst.summary, "Graine de Sylve"))

		local hiddenAgain = LootRules.roll("hidden", 9, { hasBlueprint = false, hasSeed = true })
		t:isNil(hiddenAgain.seedItem, "no seed once owned")
		t:isFalse(contains(hiddenAgain.summary, "Graine de Sylve"))

		local neither = LootRules.roll("hidden", 9, nil)
		t:equal(neither.seedItem, "GraineDeSylve", "nil options means first time")
	end)
end
