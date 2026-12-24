-- Unit tests for the pure Bestiary screen view model: 25 species, biome counters,
-- unknown/discovered/tamed/chroma states and payload sanitisation.

local BestiaryViewModel = require("../../src/shared/Game/BestiaryViewModel")
local CreatureDefs = require("../../src/shared/Config/CreatureDefs")
local Strings = require("../../src/shared/UI/Strings")

return function(t)
	t:test("empty bestiary hides names and anecdotes and counts 0/25", function()
		local payload = BestiaryViewModel.buildPayload({}, CreatureDefs.ALL)
		t:equal(payload.total, 25)
		t:equal(#payload.species, 25)
		t:equal(payload.discoveredCount, 0)
		t:equal(payload.biomeCounts[1].biome, "Foret")
		t:equal(payload.biomeCounts[1].discovered, 0)
		t:equal(payload.biomeCounts[1].total, 5)
		t:equal(payload.biomeCounts[2].biome, "Desert")
		local view = BestiaryViewModel.fromPayload(payload)
		t:equal(#view.species, 25)
		t:equal(view.species[1].state, "unknown")
		t:equal(view.species[1].stateLabel, "Inconnu")
		t:equal(view.species[1].hidden, true)
		t:equal(view.species[1].displayName, "???")
		t:equal(view.species[1].anecdote, "")
		t:equal(view.biomeCounts[1].text, "Forêt de Sylve : 0/5")
		t:equal(view.completionText, "0/25 espèces découvertes")
		t:equal(view.countsText, "Découverts 0/25 · Apprivoisés 0 · Chroma 0")
	end)

	t:test("states distinguish discovered, tamed, chroma and chroma tamed", function()
		local bestiary = {
			Sporrin = {
				discovered = true,
				tamed = true,
				chroma = false,
				chromaTamed = false,
				count = 1,
				chromaCount = 0,
			},
			Brindille = {
				discovered = true,
				tamed = false,
				chroma = false,
				chromaTamed = false,
				count = 0,
				chromaCount = 0,
			},
			Chantelune = {
				discovered = true,
				tamed = false,
				chroma = true,
				chromaTamed = false,
				count = 0,
				chromaCount = 0,
			},
			Sylvocorne = {
				discovered = true,
				tamed = true,
				chroma = true,
				chromaTamed = true,
				count = 1,
				chromaCount = 1,
			},
			Sablix = { discovered = true, tamed = false, count = 0 },
		}
		local payload = BestiaryViewModel.buildPayload(bestiary, CreatureDefs.ALL)
		t:equal(payload.discoveredCount, 5)
		t:equal(payload.tamedCount, 2)
		t:equal(payload.chromaCount, 2)
		t:equal(payload.biomeCounts[1].discovered, 4)
		t:equal(payload.biomeCounts[2].discovered, 1)
		local view = BestiaryViewModel.fromPayload(payload)
		local byId = {}
		for _, entry in view.species do
			byId[entry.id] = entry
		end
		t:equal(byId.Sporrin.state, "tamed")
		t:equal(byId.Sporrin.stateLabel, "Apprivoisé")
		t:equal(byId.Sporrin.displayName, "Sporrin")
		t:isTrue(#byId.Sporrin.anecdote > 0)
		t:equal(byId.Brindille.state, "discovered")
		t:equal(byId.Brindille.stateLabel, "Découvert")
		t:equal(byId.Chantelune.state, "chroma")
		t:equal(byId.Chantelune.stateLabel, "Chroma")
		t:equal(byId.Sylvocorne.chromaTamed, true)
		t:equal(byId.Sylvocorne.state, "chroma")
		t:equal(byId.Sablix.state, "discovered")
		t:equal(byId.Moussarbre.state, "unknown")
		t:equal(byId.Moussarbre.displayName, "???")
		t:equal(view.completionText, "5/25 espèces découvertes")
		t:equal(view.biomeCounts[1].text, "Forêt de Sylve : 4/5")
		t:equal(view.biomeCounts[2].text, "Désert de cristal : 1/5")
		t:equal(view.biomeCounts[3].text, "Royaume glacé : 0/5")
		t:equal(view.biomeCounts[4].text, "Îles célestes : 0/5")
		t:equal(view.biomeCounts[5].text, "Monde volcanique : 0/5")
		t:equal(BestiaryViewModel.rarityLabel("Legendary"), "Légendaire")
		t:equal(BestiaryViewModel.stateLabel("bogus"), "Inconnu")
		t:equal(BestiaryViewModel.sortKey("chroma"), 4)
	end)

	t:test("fromPayload sanitises malformed and missing fields", function()
		local view = BestiaryViewModel.fromPayload({
			species = {
				"bad",
				{ id = "Sporrin", name = 42, state = "weird", discovered = true, chroma = true, anecdote = "ok" },
				{ id = "Sablix", biome = "Desert", state = "tamed", tamed = true, count = 3, chromaCount = 2 },
			},
			biomeCounts = { { biome = "Foret", discovered = 1, total = 5 } },
		})
		t:equal(#view.species, 2)
		t:equal(view.species[1].id, "Sporrin")
		t:equal(view.species[1].state, "chroma", "chroma flag wins over invalid state")
		t:equal(view.species[1].displayName, "Sporrin")
		t:equal(view.species[1].anecdote, "ok")
		t:equal(view.species[2].state, "tamed")
		t:equal(view.species[2].count, 3)
		t:equal(view.species[2].chromaCount, 2)
		t:equal(view.species[2].displayName, "Sablix")
		t:equal(view.biomeCounts[1].text, "Forêt de Sylve : 1/5")
		t:equal(#BestiaryViewModel.fromPayload(nil).species, 0)
	end)

	t:test("English translations cover Echo names, zones, anecdotes, rarities, states and counters", function()
		local function en(key: string, vars: { [string]: any }?): string
			return Strings.translate("en", key, vars)
		end
		local function localize(value: string): string
			return Strings.localizeReward("en", value)
		end
		local payload = BestiaryViewModel.buildPayload({
			Brindille = { discovered = true, tamed = true, count = 1 },
			Sporrin = { discovered = true, chroma = true },
		}, CreatureDefs.ALL)
		local view = BestiaryViewModel.fromPayload(payload, en, localize)
		local byId = {}
		for _, entry in view.species do
			byId[entry.id] = entry
		end
		t:equal(byId.Brindille.displayName, "Twiggy")
		t:equal(byId.Brindille.zone, "West edge")
		t:equal(byId.Brindille.stateLabel, "Tamed")
		t:equal(byId.Brindille.rarityLabel, "Common")
		t:isTrue(string.find(byId.Brindille.anecdote, "wooden fawn", 1, true) ~= nil)
		t:equal(byId.Sporrin.displayName, "Sporrin")
		t:equal(byId.Sporrin.stateLabel, "Chroma")
		t:equal(byId.Sporrin.chroma, true)
		t:equal(byId.Sporrin.chromaDiscovered, true)
		t:equal(byId.Moussarbre.displayName, "???")
		t:equal(byId.Moussarbre.stateLabel, "Unknown")
		t:equal(byId.Moussarbre.anecdote, "")
		t:equal(view.completionText, "2/25 species discovered")
		t:equal(view.countsText, "Discovered 2/25 · Tamed 1 · Chroma 1")
		t:equal(view.biomeCounts[1].text, "Sylve Forest: 2/5")
		t:equal(view.biomeCounts[2].text, "Crystal Desert: 0/5")
		t:equal(view.biomeCounts[3].text, "Frozen Kingdom: 0/5")
		t:equal(view.biomeCounts[4].text, "Sky Islands: 0/5")
		t:equal(view.biomeCounts[5].text, "Volcanic World: 0/5")
		t:equal(BestiaryViewModel.stateLabel("discovered", en), "Discovered")
		t:equal(BestiaryViewModel.rarityLabel("Legendary", en), "Legendary")
	end)
end
