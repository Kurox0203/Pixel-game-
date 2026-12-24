-- Unit tests for biomes 2-5 pure data: island plans, secrets, decor kits, events, loot tables,
-- ambience cues, Exposition rarities and profile secret slots.

local AssetBudget = require("../../src/shared/Game/AssetBudget")
local AudioDefs = require("../../src/shared/Game/AudioDefs")
local BiomeDefs = require("../../src/shared/Config/BiomeDefs")
local BiomeKits = require("../../src/shared/Game/BiomeKits")
local BiomeSecrets = require("../../src/shared/Game/BiomeSecrets")
local CreatureDefs = require("../../src/shared/Config/CreatureDefs")
local EventRules = require("../../src/shared/Game/EventRules")
local ExpositionRules = require("../../src/shared/Game/ExpositionRules")
local LootRules = require("../../src/shared/Game/LootRules")
local ProfileTemplate = require("../../src/server/Data/ProfileTemplate")

local NEW_BIOMES = { "Desert", "RoyaumeGlace", "IlesCelestes", "MondeVolcanique" }

local EXPECTED = {
	Desert = {
		name = "Désert de cristal",
		resources = { "SableDeVerre", "EclatDAmbre", "EclatDeQuartz", "CoeurDeSoleil" },
		totems = { "Cristal_1", "Cristal_2", "Cristal_3" },
		secret = { "CoeurDeSoleil", "NoyauDAmbre", "Solarion", "Cristal résonant" },
		event = "Sandstorm",
		eventResource = "EclatDeQuartz",
		eventReward = "CoeurDeSoleil",
		eventRewardAmount = 1,
		eventActive = 75,
		loot = {
			common = { "SableDeVerre", "EclatDAmbre", "EclatDeQuartz" },
			rare = "CoeurDeSoleil",
			bait = "AppatMineral",
			pathSeed = "GraineDAmbre",
			hiddenBlueprint = "Laboratoire",
		},
		ambience = "ambience_desert",
	},
	RoyaumeGlace = {
		name = "Royaume glacé",
		resources = { "GlaceBleue", "NeigeTassee", "MineraiDeGivre", "EclatDAurore" },
		totems = { "Socle_1", "Socle_2", "Socle_3" },
		secret = { "EclatDAurore", "NoyauDeGivre", "Stellacorne", "Socle de givre" },
		event = "Aurora",
		eventResource = "EclatDAurore",
		eventReward = "EclatDAurore",
		eventRewardAmount = 1,
		eventActive = 70,
		loot = {
			common = { "GlaceBleue", "NeigeTassee", "MineraiDeGivre" },
			rare = "EclatDAurore",
			bait = "AppatDeGivre",
			pathSeed = "GraineDeGivre",
			hiddenBlueprint = "Exposition",
		},
		ambience = "ambience_glace",
	},
	IlesCelestes = {
		name = "Îles célestes",
		resources = { "BoisFlottant", "PlumeDeNuage", "EtherLeger", "EclatDEtoile" },
		totems = { "Girouette_1", "Girouette_2", "Girouette_3" },
		secret = { "EclatDEtoile", "NoyauDEther", "Etherion", "Girouette de vent" },
		event = "GoldenIsland",
		eventResource = "EtherLeger",
		eventReward = "EclatDEtoile",
		eventRewardAmount = 1,
		eventActive = 90,
		loot = {
			common = { "BoisFlottant", "PlumeDeNuage", "EtherLeger" },
			rare = "EclatDEtoile",
			bait = "AppatDEther",
			pathBlueprint = "Jardin",
			hiddenSeed = "GraineDEther",
		},
		ambience = "ambience_celestes",
	},
	MondeVolcanique = {
		name = "Monde volcanique",
		resources = { "Basalte", "Soufre", "BraiseVive", "CoeurDeMagma" },
		totems = { "Vanne_1", "Vanne_2", "Vanne_3" },
		secret = { "GlaceBleue", "NoyauDeMagma", "Volkanos", "Vanne de lave" },
		event = "Eruption",
		eventResource = "BraiseVive",
		eventReward = "BraiseVive",
		eventRewardAmount = 2,
		eventActive = 80,
		loot = {
			common = { "Basalte", "Soufre", "BraiseVive" },
			rare = "CoeurDeMagma",
			bait = "AppatDeBraise",
			pathSeed = "GraineDeBraise",
			hiddenBlueprint = "Exposition",
		},
		ambience = "ambience_volcan",
	},
}

local function inBounds(island, x: number, z: number): boolean
	local halfW = island.width / 2
	local halfD = island.depth / 2
	return x >= island.center.x - halfW
		and x <= island.center.x + halfW
		and z >= island.center.z - halfD
		and z <= island.center.z + halfD
end

return function(t)
	t:test("five biome definitions: valid 20 x 20 plans, flat nodes, chests, totems and extras", function()
		t:equal(#BiomeDefs.ALL, 5)
		t:equal(#BiomeDefs.IDS, 5)
		local seenNodes: { [string]: boolean } = {}
		for index, biomeId in BiomeDefs.IDS do
			local def = BiomeDefs.get(biomeId)
			t:isTrue(def ~= nil, biomeId)
			t:equal(def.id, BiomeDefs.ALL[index].id)
			local island = def.island
			t:equal(island.width, 160)
			t:equal(island.depth, 160)
			t:equal(island.grid, 20)
			t:equal(#island.heightPlan, 20)
			for row, line in island.heightPlan do
				t:equal(#line, 20, string.format("%s row %d", biomeId, row))
			end
			t:equal(BiomeDefs.terrainTriangles(island), 4800)
			t:equal(#def.resources, 4, biomeId .. " resources")
			t:equal(#def.chests, 2, biomeId .. " chests")
			t:equal(#def.totems, 3, biomeId .. " totems")
			for _, node in def.resources do
				t:isTrue(seenNodes[node.nodeName] ~= true, "unique node name " .. node.nodeName)
				seenNodes[node.nodeName] = true
				t:isTrue(table.find(ProfileTemplate.RESOURCES, node.id) ~= nil, node.id .. " in profile")
				t:isTrue(inBounds(island, node.position.x, node.position.z), node.nodeName .. " in bounds")
				t:equal(BiomeDefs.levelAt(island, node.position.x, node.position.z), 0, node.nodeName .. " flat")
			end
			local vein = def.coopVein
			local rareResource = def.resources[#def.resources]
			t:isTrue(rareResource.rare, biomeId .. " last resource is rare")
			t:equal(vein.partName, "CoopVein")
			t:equal(vein.name, "Grande veine")
			t:equal(vein.resourceId, rareResource.id, biomeId .. " coop vein rare resource")
			t:equal(vein.resourceName, rareResource.name)
			t:isTrue(inBounds(island, vein.position.x, vein.position.z), biomeId .. " coop vein in bounds")
			t:equal(BiomeDefs.levelAt(island, vein.position.x, vein.position.z), 0, biomeId .. " coop vein flat")
			for _, chest in def.chests do
				t:isTrue(inBounds(island, chest.position.x, chest.position.z), biomeId .. " " .. chest.id)
			end
			for _, totem in def.totems do
				t:isTrue(inBounds(island, totem.position.x, totem.position.z), biomeId .. " " .. totem.partName)
			end
			t:isTrue(inBounds(island, def.vault.x, def.vault.z), biomeId .. " vault")
			t:isTrue(inBounds(island, def.moussarbre.x, def.moussarbre.z), biomeId .. " guardian")
			t:isTrue(inBounds(island, def.returnBoard.x, def.returnBoard.z), biomeId .. " return board")
			t:isTrue(inBounds(island, def.dock.x, def.dock.z), biomeId .. " dock")
			t:isTrue(inBounds(island, def.stream.from.x, def.stream.from.z), biomeId .. " stream from")
			t:isTrue(inBounds(island, def.stream.to.x, def.stream.to.z), biomeId .. " stream to")
			t:isTrue(inBounds(island, def.waterfall.x, def.waterfall.z), biomeId .. " waterfall")
		end
		for _, biomeId in NEW_BIOMES do
			local def = BiomeDefs.get(biomeId)
			local expected = EXPECTED[biomeId]
			t:equal(def.name, expected.name)
			for index, resourceId in expected.resources do
				t:equal(def.resources[index].id, resourceId, biomeId .. " resource " .. index)
			end
			for index, partName in expected.totems do
				t:equal(def.totems[index].partName, partName, biomeId .. " totem " .. index)
			end
		end
		local celestes = BiomeDefs.get("IlesCelestes")
		t:isTrue(celestes.extraMechanism ~= nil, "Célestes cloud bells")
		t:equal(celestes.extraMechanism.kind, "Cloche")
		t:equal(celestes.extraMechanism.count, 3)
		t:deepEqual(celestes.extraMechanism.partNames, { "Cloche_1", "Cloche_2", "Cloche_3" })
		t:isNil(BiomeDefs.get("Unknown"))
	end)

	t:test("biome secrets define 3-bell costs, unique cores and guardian names", function()
		t:equal(#BiomeSecrets.ORDER, 5)
		local seenCores: { [string]: boolean } = {}
		for _, biomeId in BiomeSecrets.ORDER do
			local def = BiomeSecrets.get(biomeId)
			t:isTrue(def ~= nil, "secret for " .. biomeId)
			t:equal(def.biomeId, biomeId)
			t:isTrue(seenCores[def.coreId] ~= true, "unique core " .. def.coreId)
			seenCores[def.coreId] = true
			t:isTrue(table.find(ProfileTemplate.RESOURCES, def.resourceId) ~= nil, def.resourceId)
			t:isTrue(string.find(def.activatedText, "%d", 1, true) ~= nil)
			t:isTrue(string.find(def.solvedText, def.coreName, 1, true) ~= nil)
			if biomeId ~= "Foret" then
				local expected = EXPECTED[biomeId]
				t:equal(def.resourceId, expected.secret[1])
				t:equal(def.coreId, expected.secret[2])
				t:equal(def.guardianId, expected.secret[3])
				t:equal(def.promptName, expected.secret[4])
			end
			local profile = ProfileTemplate.new()
			t:isFalse(profile.secrets[biomeId], "secret slot " .. biomeId)
		end
		t:isNil(BiomeSecrets.get("Unknown"))
	end)

	t:test("four decor kits: 8 models each, 4 tones per face and AssetBudget validation", function()
		t:equal(#BiomeKits.BIOME_IDS, 4)
		for _, biomeId in NEW_BIOMES do
			local models = BiomeKits.modelsFor(biomeId)
			t:equal(#models, 8, biomeId .. " models")
			local seen: { [string]: boolean } = {}
			for _, model in models do
				t:isNil(seen[model.id], "duplicate model " .. tostring(model.id))
				seen[model.id] = true
				t:equal(model.parts, #model.boxes, biomeId .. "/" .. model.id .. " boxes")
				t:equal(model.triangles, model.parts * 12)
				t:equal(model.meshParts, 0)
				t:equal(model.tonesPerFace, 4)
				t:isTrue(model.parts >= 1 and model.parts <= 25)
				t:isTrue(BiomeKits.get(biomeId, model.id) == model)
			end
		end
		local result = BiomeKits.validateAll(AssetBudget)
		t:isTrue(result.ok, table.concat(result.errors, "\n") .. table.concat(result.warnings, "\n"))
		t:equal(#result.errors, 0)
		t:equal(#result.warnings, 0)
	end)

	t:test("events: one config per biome, deterministic delay, active multiplier and reward", function()
		local seenEvents: { [string]: boolean } = {}
		for _, biomeId in BiomeDefs.IDS do
			local expected = EXPECTED[biomeId]
			local config = EventRules.forBiome(biomeId)
			t:isTrue(seenEvents[config.id] ~= true, "unique event " .. config.id)
			seenEvents[config.id] = true
			t:equal(config.biomeId, biomeId)
			t:equal(EventRules.get(config.id), config)
			t:equal(config.warningSeconds, 5)
			t:equal(config.endingSeconds, 3)
			t:equal(config.multiplier, 2)
			t:equal(config.rewardThreshold, 5)
			t:equal(config.minDelaySeconds, 90)
			t:equal(config.maxDelaySeconds, 150)
			if expected ~= nil then
				t:equal(config.id, expected.event)
				t:equal(config.multiplierResource, expected.eventResource)
				t:equal(config.rewardResource, expected.eventReward)
				t:equal(config.rewardAmount, expected.eventRewardAmount)
				t:equal(config.activeSeconds, expected.eventActive)
			end
			local state = EventRules.new(0, biomeId)
			t:equal(state.eventId, config.id)
			t:equal(state.remaining, 90)
			local delay = EventRules.triggerDelay(42, biomeId)
			t:isTrue(delay >= 90 and delay <= 150)
			t:equal(delay, EventRules.triggerDelay(42, biomeId))
			t:isNil(EventRules.step(state, state.remaining - 0.5))
			t:equal(EventRules.step(state, 0.5), "Warning")
			t:equal(EventRules.step(state, 5), "Active")
			t:equal(state.remaining, config.activeSeconds)
			t:equal(EventRules.harvestMultiplier(state, config.multiplierResource), 2)
			t:equal(EventRules.harvestMultiplier(state, "BoisDeSylve"), 1)
			t:equal(EventRules.rewardAmount(4, biomeId), 0)
			t:equal(EventRules.rewardAmount(5, biomeId), config.rewardAmount)
			t:equal(EventRules.rewardAmount(5, config.id), config.rewardAmount)
		end
		t:equal(EventRules.forBiome("Unknown").id, "SporeRain")
	end)

	t:test("loot tables per biome: three commons, rare roll, bait and blueprint/seed guarantees", function()
		for _, biomeId in NEW_BIOMES do
			local expected = EXPECTED[biomeId]
			local config = LootRules.config(biomeId)
			t:deepEqual(config.common, expected.loot.common)
			t:equal(config.rare, expected.loot.rare)
			t:equal(config.baitId, expected.loot.bait)
			t:equal(config.pathBlueprint, expected.loot.pathBlueprint)
			t:equal(config.hiddenBlueprint, expected.loot.hiddenBlueprint)
			t:equal(config.pathSeed, expected.loot.pathSeed)
			t:equal(config.hiddenSeed, expected.loot.hiddenSeed)
			local sawRare, sawNoRare = false, false
			for seed = 1, 200 do
				local path = LootRules.roll("path", seed, { hasBlueprint = false, hasSeed = false }, biomeId)
				t:equal(path.kind, "path")
				t:isTrue(path.commonTotal >= 25 and path.commonTotal <= 35)
				local sum = 0
				for _, resourceId in config.common do
					t:isTrue((path.resources[resourceId] or 0) > 0, biomeId .. " " .. resourceId)
					sum += path.resources[resourceId] or 0
				end
				t:equal(sum, path.commonTotal)
				t:isTrue(path.baits >= 1 and path.baits <= 2)
				t:isTrue(string.find(path.summary, config.baitName, 1, true) ~= nil)
				if path.rare then
					sawRare = true
					t:equal(path.resources[config.rare], 1)
				else
					sawNoRare = true
					t:isNil(path.resources[config.rare])
				end
				t:equal(path.blueprint, config.pathBlueprint)
				t:equal(path.seedItem, config.pathSeed)
				local hidden = LootRules.roll("hidden", seed, { hasBlueprint = false, hasSeed = false }, biomeId)
				t:equal(hidden.kind, "hidden")
				t:equal(hidden.blueprint, config.hiddenBlueprint)
				t:equal(hidden.seedItem, config.hiddenSeed)
				local again = LootRules.roll("path", seed, { hasBlueprint = true, hasSeed = true }, biomeId)
				t:isNil(again.blueprint)
				t:isNil(again.seedItem)
				t:equal(again.commonTotal, path.commonTotal, "ownership flags keep the seed sequence")
			end
			t:isTrue(sawRare and sawNoRare, biomeId .. " rare and non-rare occur")
		end
		t:equal(LootRules.config("Unknown").common[1], "BoisDeSylve")
	end)

	t:test("ambience cues, Exposition rarities and 5 species per biome are complete", function()
		for _, biomeId in NEW_BIOMES do
			local expected = EXPECTED[biomeId]
			local cue = AudioDefs.get(expected.ambience)
			t:isTrue(cue ~= nil, "cue " .. expected.ambience)
			t:equal(cue.category, "ambience")
			t:isTrue(cue.looped == true, expected.ambience .. " looped")
			local roster = CreatureDefs.forBiome(biomeId)
			t:equal(#roster, 5, biomeId .. " Echoes")
			for _, def in roster do
				t:equal(def.biome, biomeId)
				t:equal(ExpositionRules.ECHO_RARITY[def.id], def.rarity, def.id .. " rarity")
			end
		end
		t:equal(#AudioDefs.list(), 25)
		local seen: { [string]: boolean } = {}
		for _, def in CreatureDefs.ALL do
			t:equal(ExpositionRules.ECHO_RARITY[def.id], def.rarity, def.id)
			t:isNil(seen[def.id])
			seen[def.id] = true
		end
		t:equal(#CreatureDefs.ALL, 25)
	end)
end
