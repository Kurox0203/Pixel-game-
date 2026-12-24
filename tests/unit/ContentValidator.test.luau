-- Unit tests for the phase 9 content validator against the real BLOCK EXPRESS content tables
-- and manifests, plus targeted corruption cases (broken strings, recipe, icon, audio, biome).

local fs = require("@lune/fs")
local serde = require("@lune/serde")
local ContentValidator = require("../../src/shared/Game/ContentValidator")
local BiomeDefs = require("../../src/shared/Config/BiomeDefs")
local QuestDefs = require("../../src/shared/Config/QuestDefs")
local RecipeDefs = require("../../src/shared/Config/RecipeDefs")
local CreatureDefs = require("../../src/shared/Config/CreatureDefs")
local IconDefs = require("../../src/shared/UI/IconDefs")
local AudioDefs = require("../../src/shared/Game/AudioDefs")
local Strings = require("../../src/shared/UI/Strings")
local AssetBudget = require("../../src/shared/Game/AssetBudget")

local function decode(path: string): any
	return serde.decode("json", fs.readFile(path))
end

local function baseBundle()
	return {
		biomes = BiomeDefs,
		questDefs = QuestDefs,
		recipes = RecipeDefs,
		creatures = CreatureDefs,
		icons = IconDefs,
		audioDefs = AudioDefs,
		strings = Strings,
		uiManifest = decode("assets/BLOCK_EXPRESS/ui/ui-manifest.json"),
		audioManifest = decode("assets/BLOCK_EXPRESS/audio/audio-manifest.json"),
		assetBudget = AssetBudget,
	}
end

local function contains(list, fragment: string): boolean
	for _, message in list do
		if string.find(message, fragment, 1, true) ~= nil then
			return true
		end
	end
	return false
end

return function(t)
	t:test("real content passes: 25 quests, 10 Echoes, 34 recipes, 45 icons, 21 cues and FR/EN keys", function()
		local bundle = baseBundle()
		local result = ContentValidator.validate(bundle)
		t:isTrue(result.ok, table.concat(result.errors, "\n"))
		t:equal(#result.errors, 0)
		t:equal(result.stats.biomes, 1)
		t:equal(result.stats.quests, 25)
		t:equal(result.stats.creatures, 10)
		t:equal(result.stats.recipes, 34)
		t:equal(result.stats.icons, 45)
		t:equal(result.stats.audioCues, 21)
		t:isTrue(result.stats.stringsChecked >= 170)
		-- Biome 2-5 content is not built yet and is reported as warnings, not errors.
		t:equal(#result.warnings, 7)
		t:isTrue(contains(result.warnings, "plan not defined yet for Desert"))
		t:isTrue(contains(result.warnings, "RoyaumeGlace has no Echo list yet"))
		t:isFalse(ContentValidator.validate(nil).ok)
	end)

	t:test("strings parity and content keys catch missing EN translations", function()
		local bundle = baseBundle()
		local hiddenKey = "questDef.foret_1_bienvenue.name"
		bundle.strings = {
			keys = function(language)
				local out = {}
				for _, key in Strings.keys(language) do
					if not (language == "en" and key == hiddenKey) then
						table.insert(out, key)
					end
				end
				return out
			end,
			hasKey = function(language, key)
				if language == "en" and key == hiddenKey then
					return false
				end
				return Strings.hasKey(language, key)
			end,
		}
		local result = ContentValidator.validate(bundle)
		t:isFalse(result.ok)
		t:isTrue(contains(result.errors, "EN is missing " .. hiddenKey))
		t:isTrue(contains(result.errors, "missing EN string " .. hiddenKey))

		local brokenStrings = baseBundle()
		brokenStrings.strings = {
			keys = function(language)
				return Strings.keys(language)
			end,
			hasKey = function(language, key)
				if key == "res.BoisDeSylve" then
					return false
				end
				return Strings.hasKey(language, key)
			end,
		}
		local broken = ContentValidator.validate(brokenStrings)
		t:isFalse(broken.ok)
		t:isTrue(contains(broken.errors, "res.BoisDeSylve"))
	end)

	t:test("corrupted recipes, Echoes, quests, icons, audio and biome plans are rejected", function()
		-- Recipe with unknown ingredient and unknown core.
		local bundle = baseBundle()
		local recipes = table.clone(RecipeDefs.ALL)
		local badRecipe = table.clone(recipes[1])
		badRecipe.id = "wagon_test_bad"
		badRecipe.ingredients = { { id = "MateriauInconnu", amount = 0 } }
		badRecipe.requiresCore = "NoyauInconnu"
		badRecipe.output = { kind = "unknown_kind" }
		table.insert(recipes, badRecipe)
		bundle.recipes = { ALL = recipes, BY_ID = RecipeDefs.BY_ID }
		local recipeResult = ContentValidator.validate(bundle)
		t:isFalse(recipeResult.ok)
		t:isTrue(contains(recipeResult.errors, "unknown ingredient MateriauInconnu"))
		t:isTrue(contains(recipeResult.errors, "amount must be positive"))
		t:isTrue(contains(recipeResult.errors, "unknown core NoyauInconnu"))
		t:isTrue(contains(recipeResult.errors, "unknown output kind"))

		-- Echo with bad rarity, unknown biome, unknown bait and excess triangles.
		local bundle2 = baseBundle()
		local creatures = table.clone(CreatureDefs.ALL)
		local badEcho = table.clone(creatures[1])
		badEcho.id = "EchoTest"
		badEcho.rarity = "Mythic"
		badEcho.biome = "Atlantide"
		badEcho.bait = "AppatInconnu"
		badEcho.triangles = 99999
		table.insert(creatures, badEcho)
		bundle2.creatures = { ALL = creatures, FORET = CreatureDefs.FORET, DESERT = CreatureDefs.DESERT }
		local echoResult = ContentValidator.validate(bundle2)
		t:isFalse(echoResult.ok)
		t:isTrue(contains(echoResult.errors, "unknown biome Atlantide"))
		t:isTrue(contains(echoResult.errors, "unknown rarity Mythic"))
		t:isTrue(contains(echoResult.errors, "unknown bait AppatInconnu"))
		t:isTrue(contains(echoResult.errors, "missing FR string creature.EchoTest.name"))

		-- Duplicate quest id.
		local bundle3 = baseBundle()
		local line = table.clone(QuestDefs.LINE)
		table.insert(line, line[1])
		bundle3.questDefs = {
			LINE = line,
			SIDE = QuestDefs.SIDE,
			DAILY_POOL = QuestDefs.DAILY_POOL,
			BY_ID = QuestDefs.BY_ID,
		}
		local questResult = ContentValidator.validate(bundle3)
		t:isFalse(questResult.ok)
		t:isTrue(contains(questResult.errors, "duplicate id " .. QuestDefs.LINE[1].id))
	end)

	t:test("manifests and biome plans inconsistencies are rejected", function()
		-- Missing icon, icon mismatch and wrong count in ui-manifest.
		local bundle = baseBundle()
		table.remove(bundle.uiManifest.icons)
		bundle.uiManifest.counts.icons = #bundle.uiManifest.icons
		local iconResult = ContentValidator.validate(bundle)
		t:isFalse(iconResult.ok)
		t:isTrue(contains(iconResult.errors, "ui-manifest: missing icon"))
		t:isTrue(contains(iconResult.errors, "counts.icons does not match IconDefs"))
		local ghostBundle = baseBundle()
		local ghostIcon = table.clone(ghostBundle.uiManifest.icons[1])
		ghostIcon.id = "ghost_icon"
		ghostIcon.file = "icons/ghost_icon.svg"
		table.insert(ghostBundle.uiManifest.icons, ghostIcon)
		ghostBundle.uiManifest.counts.icons = #ghostBundle.uiManifest.icons
		local ghostResult = ContentValidator.validate(ghostBundle)
		t:isFalse(ghostResult.ok)
		t:isTrue(contains(ghostResult.errors, "icon ghost_icon is not declared in IconDefs"))

		local bundle2 = baseBundle()
		bundle2.uiManifest.icons[1].glyph = "?"
		bundle2.uiManifest.icons[1].tone = "wrong"
		local mismatch = ContentValidator.validate(bundle2)
		t:isFalse(mismatch.ok)
		t:isTrue(contains(mismatch.errors, "tone differs from ui-manifest"))
		t:isTrue(contains(mismatch.errors, "glyph differs from ui-manifest"))

		-- Missing audio cue and extra undeclared cue.
		local bundle3 = baseBundle()
		table.remove(bundle3.audioManifest.cues)
		local ghostCue = table.clone(bundle3.audioManifest.cues[1])
		ghostCue.cue = "ghost_cue"
		ghostCue.file = "ghost_cue.wav"
		table.insert(bundle3.audioManifest.cues, ghostCue)
		local audioResult = ContentValidator.validate(bundle3)
		t:isFalse(audioResult.ok)
		t:isTrue(contains(audioResult.errors, "audio-manifest: missing cue"))
		t:isTrue(contains(audioResult.errors, "is not declared in AudioDefs"))

		-- Broken biome island plan (wrong row count, bad characters, duplicate resource node).
		local bundle4 = baseBundle()
		local forest = table.clone(BiomeDefs.Foret)
		local island = table.clone(forest.island)
		island.heightPlan = table.clone(island.heightPlan)
		island.heightPlan[1] = "short"
		island.heightPlan[2] = string.rep("x", island.grid)
		table.remove(island.heightPlan)
		forest.island = island
		local resources = table.clone(forest.resources)
		resources[2] = table.clone(resources[1])
		forest.resources = resources
		bundle4.biomes = { Foret = forest }
		local biomeResult = ContentValidator.validate(bundle4)
		t:isFalse(biomeResult.ok)
		t:isTrue(contains(biomeResult.errors, "heightPlan must have"))
		t:isTrue(contains(biomeResult.errors, "duplicate nodeName"))
	end)
end
