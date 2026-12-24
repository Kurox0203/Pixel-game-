-- Unit tests for the pure Echo rules: weighted spawns over 10 000 draws, legendary gating by the
-- biome secret, chroma odds, bait outcomes, bestiary discovery/taming (species and chroma
-- separately), respawn range and animation poses.

local TameRules = require("../../src/shared/Game/TameRules")
local CreatureDefs = require("../../src/shared/Config/CreatureDefs")
local ExpositionRules = require("../../src/shared/Game/ExpositionRules")

return function(t)
	t:test("10 000 spawn rolls follow 60/27/10/3 weights and gate legendaries behind the secret", function()
		local defs = CreatureDefs.forBiome("Foret")
		local counts = { Common = 0, Rare = 0, Epic = 0, Legendary = 0 }
		local perSpecies: { [string]: number } = {}
		local rolls = 10000
		for seed = 1, rolls do
			local def = TameRules.rollSpawn(seed * 7 + 3, defs, "Foret", true)
			t:isTrue(def ~= nil)
			counts[def.rarity] += 1
			perSpecies[def.id] = (perSpecies[def.id] or 0) + 1
		end
		local tolerance = 0.012
		t:isTrue(math.abs(counts.Common / rolls - 0.60) < tolerance, "Common ~60%: " .. counts.Common)
		t:isTrue(math.abs(counts.Rare / rolls - 0.27) < tolerance, "Rare ~27%: " .. counts.Rare)
		t:isTrue(math.abs(counts.Epic / rolls - 0.10) < tolerance, "Epic ~10%: " .. counts.Epic)
		t:isTrue(math.abs(counts.Legendary / rolls - 0.03) < tolerance, "Legendary ~3%: " .. counts.Legendary)
		-- Spawns are shared across the 5 species; commons split between Sporrin and Brindille.
		for _, id in { "Sporrin", "Brindille", "Chantelune", "Sylvocorne", "Moussarbre" } do
			t:isTrue((perSpecies[id] or 0) > 0, "species rolled: " .. id)
		end
		t:isTrue(math.abs((perSpecies.Sporrin or 0) - (perSpecies.Brindille or 0)) < rolls * 0.02)

		local lockedCounts = { Common = 0, Rare = 0, Epic = 0, Legendary = 0 }
		for seed = 1, 4000 do
			local def = TameRules.rollSpawn(seed * 13 + 5, defs, "Foret", false)
			t:isTrue(def ~= nil)
			lockedCounts[def.rarity] += 1
		end
		t:equal(lockedCounts.Legendary, 0, "no legendary before the secret")
		t:isTrue(math.abs(lockedCounts.Common / 4000 - 60 / 97) < 0.015)
		t:isTrue(math.abs(lockedCounts.Rare / 4000 - 27 / 97) < 0.015)
		t:isTrue(math.abs(lockedCounts.Epic / 4000 - 10 / 97) < 0.015)

		-- Desert pool only returns Desert species and also gates Solarion.
		local desert = CreatureDefs.forBiome("Desert")
		for seed = 1, 200 do
			local def = TameRules.rollSpawn(seed * 17, desert, "Desert", false)
			t:isTrue(def ~= nil and def.biome == "Desert")
			t:isTrue(def.rarity ~= "Legendary", "Solarion gated by the Desert secret")
		end
		t:isNil(TameRules.rollSpawn(1, {}, "Foret", true))
	end)

	t:test("chroma roll uses 1/64 (C/R/É) and 1/100 (legendary) and respawn is 60-90 s", function()
		local function rate(rarity: string, rolls: number): number
			local hits = 0
			for seed = 1, rolls do
				if TameRules.rollChroma(seed * 19 + 1, rarity) then
					hits += 1
				end
			end
			return hits / rolls
		end
		local commonRate = rate("Common", 6400)
		local rareRate = rate("Rare", 6400)
		local epicRate = rate("Epic", 6400)
		local legendaryRate = rate("Legendary", 10000)
		t:isTrue(math.abs(commonRate - 1 / 64) < 0.008, "common chroma ~1/64: " .. commonRate)
		t:isTrue(math.abs(rareRate - 1 / 64) < 0.008, "rare chroma ~1/64: " .. rareRate)
		t:isTrue(math.abs(epicRate - 1 / 64) < 0.008, "epic chroma ~1/64: " .. epicRate)
		t:isTrue(math.abs(legendaryRate - 1 / 100) < 0.008, "legendary chroma ~1/100: " .. legendaryRate)
		t:isFalse(TameRules.rollChroma(1, "Unknown"))
		t:isTrue(TameRules.rollChroma(1, "Legendary") == TameRules.rollChroma(1, "Legendary"), "deterministic")
		local minRespawn, maxRespawn = 999, 0
		for seed = 1, 500 do
			local delay = TameRules.rollRespawn(seed * 7 + 2)
			t:isTrue(delay >= 60 and delay <= 90, "respawn in 60..90: " .. delay)
			minRespawn = math.min(minRespawn, delay)
			maxRespawn = math.max(maxRespawn, delay)
		end
		t:isTrue(minRespawn < 65 and maxRespawn > 85, "respawn spans the whole range")
	end)

	t:test("baits, discovery and taming pay XP once and track chroma separately", function()
		local sporrin = CreatureDefs.get("Sporrin")
		local moussarbre = CreatureDefs.get("Moussarbre")
		t:isTrue(sporrin ~= nil and moussarbre ~= nil)

		local baits = { AppatDeSylve = 2, AppatMineral = 1 }
		local first, firstId = TameRules.consumeBait(baits, "AppatDeSylve")
		t:equal(first, "good")
		t:equal(firstId, "AppatDeSylve")
		t:equal(baits.AppatDeSylve, 1)
		baits.AppatDeSylve = 0
		local bad, badId = TameRules.consumeBait(baits, "AppatDeSylve")
		t:equal(bad, "bad", "another bait is a bad bait")
		t:equal(badId, "AppatMineral")
		t:equal(baits.AppatMineral, 0)
		local none, noneId = TameRules.consumeBait(baits, "AppatDeSylve")
		t:equal(none, "none")
		t:isNil(noneId)
		local curious, curiousSeconds = TameRules.baitOutcome("good")
		t:equal(curious, "curious")
		t:equal(curiousSeconds, 10)
		local leaving, leavingSeconds = TameRules.baitOutcome("bad")
		t:equal(leaving, "leaving")
		t:equal(leavingSeconds, 30)

		local bestiary = {}
		t:isFalse(TameRules.isDiscovered(bestiary, "Sporrin"))
		t:isTrue(TameRules.canTame(bestiary, sporrin, false))
		local discovered = TameRules.discover(bestiary, sporrin, false)
		t:isTrue(discovered.first)
		t:equal(discovered.xp, 20, "common first discovery = 20 XP")
		t:isTrue(TameRules.isDiscovered(bestiary, "Sporrin"))
		local again = TameRules.discover(bestiary, sporrin, false)
		t:isFalse(again.first)
		t:equal(again.xp, 0)

		local tame = TameRules.tame(bestiary, sporrin, false)
		t:isTrue(tame.ok)
		t:equal(tame.xp, 0, "already discovered, no double XP")
		t:isTrue(bestiary.Sporrin.tamed)
		t:equal(bestiary.Sporrin.count, 1)
		t:isFalse(TameRules.isTamed(bestiary, "Sporrin", true), "chroma still tameable")
		local second, reason = TameRules.canTame(bestiary, sporrin, false)
		t:isFalse(second)
		t:equal(reason, "already_tamed")
		local duplicate = TameRules.tame(bestiary, sporrin, false)
		t:isFalse(duplicate.ok)
		t:equal(bestiary.Sporrin.count, 1, "duplicate tame does not count")

		-- Chroma is a separate tame and pays its first discovery +100 XP.
		local chromaTame = TameRules.tame(bestiary, sporrin, true)
		t:isTrue(chromaTame.ok)
		t:equal(chromaTame.xp, 100)
		t:isTrue(chromaTame.firstChroma)
		t:isTrue(bestiary.Sporrin.chroma)
		t:isTrue(bestiary.Sporrin.chromaTamed)
		t:equal(bestiary.Sporrin.chromaCount, 1)
		t:equal(bestiary.Sporrin.count, 1, "chroma does not count as the normal species")
		local chromaAgain, chromaReason = TameRules.canTame(bestiary, sporrin, true)
		t:isFalse(chromaAgain)
		t:equal(chromaReason, "already_tamed_chroma")

		-- Legendary discovery is 250 XP.
		local legendary = TameRules.discover({}, moussarbre, false)
		t:equal(legendary.xp, 250)
		local legendaryChroma = TameRules.discover({}, moussarbre, true)
		t:equal(legendaryChroma.xp, 350, "250 + 100 chroma")
	end)

	t:test("rigs stay in the 12-25 parts / budget rule and 10 active creatures fit 9 000 triangles", function()
		t:equal(#CreatureDefs.ALL, 25)
		for _, def in CreatureDefs.ALL do
			local rarity = TameRules.RARITIES[def.rarity]
			t:isTrue(rarity ~= nil, "known rarity " .. tostring(def.rarity))
			t:isTrue(def.parts >= 12 and def.parts <= 25, def.id .. " parts 12..25: " .. def.parts)
			t:equal(def.triangles, def.parts * 12)
			t:isTrue(def.triangles <= rarity.maxTriangles, def.id .. " within rarity budget")
			t:isTrue(def.meshParts <= 4)
			t:equal(def.meshParts, 0)
			t:equal(def.tonesPerFace, 4)
			t:isTrue(#def.rig.boxes == def.parts)
			t:isTrue(ExpositionRules.ECHO_RARITY[def.id] == def.rarity, "Exposition rarity table matches " .. def.id)
		end
		for _, id in CreatureDefs.FORET do
			t:isTrue(CreatureDefs.get(id) ~= nil)
			t:isTrue(CreatureDefs.get(id).biome == "Foret")
			t:isTrue(CreatureDefs.get(id).spawn ~= nil, "Forêt spawn point for " .. id)
		end
		local biomeLists = {
			Desert = CreatureDefs.DESERT,
			RoyaumeGlace = CreatureDefs.ROYAUMEGLACE,
			IlesCelestes = CreatureDefs.ILESCELESTES,
			MondeVolcanique = CreatureDefs.MONDEVOLCANIQUE,
		}
		for biomeId, list in biomeLists do
			local count = 0
			for _, id in list do
				t:isTrue(CreatureDefs.get(id) ~= nil and CreatureDefs.get(id).biome == biomeId)
				t:isTrue(CreatureDefs.get(id).spawn ~= nil, biomeId .. " spawn point for " .. id)
				count += 1
			end
			t:equal(count, 5, biomeId .. " has 5 Echoes")
		end

		-- Canonical worst-case mix of 10 active creatures: 2C + 2C + 1R + 1E + 1L ×? Use the 5
		-- Forêt species twice (a biome can only show 5 species; test both a 10-legendary-free
		-- roster and the actual max active 5 species doubles).
		local roster = {
			"Sporrin",
			"Brindille",
			"Chantelune",
			"Sylvocorne",
			"Moussarbre",
			"Sporrin",
			"Brindille",
			"Chantelune",
			"Sylvocorne",
			"Moussarbre",
		}
		local total = 0
		for _, id in roster do
			total += CreatureDefs.get(id).triangles
		end
		t:isTrue(total <= CreatureDefs.ACTIVE_BUDGET, "10 active <= 9000 tris: " .. total)
		t:isTrue(TameRules.ACTIVE_LIMIT == 10)
		-- Every biome's 5 species doubled (max 10 active on an island) fit the 9 000 budget too.
		for biomeId in biomeLists do
			local rosterTotal = 0
			for _, def in CreatureDefs.forBiome(biomeId) do
				rosterTotal += def.triangles * 2
			end
			t:isTrue(rosterTotal <= CreatureDefs.ACTIVE_BUDGET, biomeId .. " 10 active <= 9000 tris: " .. rosterTotal)
		end

		-- Animation poses: bounded idle, hopping party, chroma trail/hue.
		local idle = TameRules.animPose("idle", 1.3, false)
		t:isTrue(math.abs(idle.bob) <= 0.11 and idle.hop == 0 and not idle.trail)
		local party = TameRules.animPose("party", 0.25, true)
		t:isTrue(party.celebrating and party.hop > 0.3, "party hops")
		t:isTrue(party.trail and party.hue > 0, "chroma trail and hue")
		local curious = TameRules.animPose("curious", 0.3, false)
		t:isTrue(curious.hop >= 0)
		local leaving = TameRules.animPose("leaving", 0.4, false)
		t:isTrue(leaving.hop == 0 and leaving.yaw ~= 0)
		local invalid = TameRules.animPose("idle", 0 / 0, false)
		t:isTrue(invalid.bob == invalid.bob, "NaN time is sanitised")
	end)

	t:test("Exposition rules: 4 slots at N1, 6 at N2+, unique Echoes and auto-assign", function()
		t:equal(ExpositionRules.maxSlots(1), 4)
		t:equal(ExpositionRules.maxSlots(2), 6)
		local slots = ExpositionRules.normalize({ "Sporrin", "Sporrin", "Bad", "Chantelune" }, 1)
		t:equal(#slots, 4)
		t:equal(slots[1], "Sporrin")
		t:equal(slots[2], "")
		t:equal(slots[3], "")
		t:equal(slots[4], "Chantelune")

		local ok, reason, nextSlots = ExpositionRules.assign({}, "Sporrin", 2, 1)
		t:isTrue(ok, reason)
		t:equal(nextSlots[2], "Sporrin")
		local dup, dupReason = ExpositionRules.assign(nextSlots, "Sporrin", 3, 1)
		t:isFalse(dup)
		t:equal(dupReason, "already_assigned")
		local out, outReason = ExpositionRules.assign(nextSlots, "Brindille", 5, 1)
		t:isFalse(out)
		t:equal(outReason, "slot_out_of_range")
		local _, unknownReason = ExpositionRules.assign(nextSlots, "Inconnu", 1, 1)
		t:equal(unknownReason, "unknown_echo")
		local assigned, _, assignedSlots = ExpositionRules.assign(nextSlots, "Brindille", 5, 2)
		t:isTrue(assigned)
		t:equal(assignedSlots[5], "Brindille")
		local cleared, _, clearedSlots = ExpositionRules.clear(assignedSlots, 2, 2)
		t:isTrue(cleared)
		t:equal(clearedSlots[2], "")

		local profile = {
			wagons = { exposition = { owned = true, level = 1 } },
			exposition = { slots = {} },
		}
		local auto, slotIndex = ExpositionRules.autoAssign(profile, "Sporrin")
		t:isTrue(auto)
		t:equal(slotIndex, 1)
		t:isTrue(profile.exposition.slots[1] == "Sporrin")
		local secondAuto, secondSlot = ExpositionRules.autoAssign(profile, "Chantelune")
		t:isTrue(secondAuto)
		t:equal(secondSlot, 2)
		local dupAuto = ExpositionRules.autoAssign(profile, "Sporrin")
		t:isFalse(dupAuto)
		local noWagon = { wagons = { exposition = { owned = false, level = 0 } }, exposition = { slots = {} } }
		t:isFalse(ExpositionRules.autoAssign(noWagon, "Sporrin"))
		local rgb = ExpositionRules.figurineColor("Moussarbre")
		t:deepEqual(rgb, TameRules.RARITY_COLORS.Legendary)
	end)
end
