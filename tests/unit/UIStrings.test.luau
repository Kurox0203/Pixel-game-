local Strings = require("../../src/shared/UI/Strings")

local function placeholders(text: string): { string }
	local found: { string } = {}
	for name in string.gmatch(text, "{([%w_]+)}") do
		table.insert(found, name)
	end
	table.sort(found)
	return found
end

return function(t)
	t:test("FR and EN dictionaries expose the same keys with matching placeholders", function()
		local frKeys = Strings.keys("fr")
		local enKeys = Strings.keys("en")
		t:isTrue(#frKeys >= 560, "dictionary has all phase 8 and legacy strings")
		t:deepEqual(enKeys, frKeys)
		local shared = {
			["common.appName"] = true,
			["common.page"] = true,
			["common.robux"] = true,
			["common.seconds"] = true,
			["creature.Cristou.name"] = true,
			["creature.Dunodon.name"] = true,
			["creature.Miragelle.name"] = true,
			["creature.Miragelle.zone"] = true,
			["creature.Sablix.name"] = true,
			["creature.Sablix.zone"] = true,
			["creature.Solarion.name"] = true,
			["creature.Sporrin.name"] = true,
			["hud.biome"] = true,
			["hud.closeToast"] = true,
			["hud.menu"] = true,
			["hud.notifications"] = true,
			["hud.scanner"] = true,
			["legacy.bestiary.chromaTag"] = true,
			["legacy.bestiary.rarity.Rare"] = true,
			["legacy.bestiary.state.chroma"] = true,
			["legacy.quests.rankProgress"] = true,
			["legacy.quests.toggleBadge"] = true,
			["legacy.train.travelBase"] = true,
			["legacy.train.wagonFallback"] = true,
			["legacy.train.wagonsTitle"] = true,
			["menu.train"] = true,
			["menu.xp"] = true,
			["nav.menu"] = true,
			["nav.train"] = true,
			["res.Sporange"] = true,
			["settings.audio"] = true,
			["settings.decrease"] = true,
			["settings.english"] = true,
			["settings.french"] = true,
			["settings.increase"] = true,
			["settings.qualityAuto"] = true,
			["settings.qualityPerformance"] = true,
			["shop.tabPass"] = true,
		}
		for _, key in frKeys do
			local fr = Strings.FR[key]
			local en = Strings.EN[key]
			t:isTrue(type(fr) == "string" and #fr > 0, "FR text for " .. key)
			t:isTrue(type(en) == "string" and #en > 0, "EN text for " .. key)
			t:deepEqual(placeholders(en), placeholders(fr), "placeholders for " .. key)
			if shared[key] == nil then
				t:isTrue(en ~= fr, "EN translation differs from FR for " .. key)
			end
		end
		for key, _ in shared do
			t:isTrue(Strings.FR[key] ~= nil and Strings.EN[key] ~= nil, "shared key exists: " .. key)
		end
	end)

	t:test("translate interpolates variables, handles grammar and falls back", function()
		t:equal(Strings.translate("fr", "inventory.cargo", { used = 12, capacity = 150 }), "Soute : 12/150")
		t:equal(Strings.translate("en", "inventory.cargo", { used = 12, capacity = 150 }), "Cargo: 12/150")
		t:equal(Strings.translate("fr", "departure.countdown", { count = 30 }), "Départ dans 30 s")
		t:equal(Strings.translate("en", "settings.masterVolume", { value = 75 }), "Master volume: 75%")
		t:equal(Strings.translate("en", "departure.countdown"), "Departure in {count} s")
		t:equal(Strings.translate("xx", "menu.title"), "Menu principal")
		t:equal(Strings.translate("en", "missing.key"), "missing.key")
		t:isTrue(Strings.hasKey("en", "loot.title"))
		t:isFalse(Strings.hasKey("en", "missing.key"))
	end)

	t:test("legacy content and reward helpers localize items, quests, Echoes and recipes", function()
		for _, key in
			{
				"legacy.train.title",
				"legacy.quests.title",
				"legacy.upgrade.title",
				"legacy.bestiary.title",
				"legacy.emotes.title",
				"questDef.foret_1_bienvenue.name",
				"creature.Sporrin.name",
				"creature.Sporrin.anecdote",
				"recipe.wagon_stockage.name",
				"recipe.wagon_stockage.desc",
			}
		do
			t:isTrue(Strings.hasKey("fr", key), "FR key " .. key)
			t:isTrue(Strings.hasKey("en", key), "EN key " .. key)
		end
		t:equal(Strings.translate("en", "legacy.quests.title"), "Quests")
		t:equal(Strings.translate("fr", "legacy.quests.title"), "Quêtes")
		t:equal(Strings.itemName("en", "BoisDeSylve"), "Sylve Wood")
		t:equal(Strings.itemName("fr", "BoisDeSylve"), "Bois de Sylve")
		t:equal(Strings.itemName("en", "inconnu", "Sylve Core"), "Sylve Core")
		t:equal(
			Strings.localizeReward("en", "+50 XP · Bois de Sylve +3 · Plan Jardin · Noyau de Sylve"),
			"+50 XP · Sylve Wood +3 · Blueprint Garden · Sylve Core"
		)
		t:equal(
			Strings.localizeReward("en", "Tous les Noyaux précédents · Maillet T2 · 1 Prisme"),
			"All previous Cores · Mallet T2 · 1 Prism"
		)
		t:equal(Strings.localizeReward("fr", "+50 XP · Bois de Sylve +3"), "+50 XP · Bois de Sylve +3")
	end)

	t:test("all 20 resources and 5 biomes have FR/EN names", function()
		for _, id in
			{
				"BoisDeSylve",
				"Sporange",
				"FibreDeMousse",
				"SeveCristalline",
				"SableDeVerre",
				"EclatDAmbre",
				"EclatDeQuartz",
				"CoeurDeSoleil",
				"GlaceBleue",
				"NeigeTassee",
				"MineraiDeGivre",
				"EclatDAurore",
				"BoisFlottant",
				"PlumeDeNuage",
				"EtherLeger",
				"EclatDEtoile",
				"Basalte",
				"Soufre",
				"BraiseVive",
				"CoeurDeMagma",
			}
		do
			t:isTrue(Strings.hasKey("fr", "res." .. id), "FR res " .. id)
			t:isTrue(Strings.hasKey("en", "res." .. id), "EN res " .. id)
		end
		for _, id in { "Foret", "Desert", "RoyaumeGlace", "IlesCelestes", "MondeVolcanique" } do
			t:isTrue(Strings.hasKey("fr", "biome." .. id), "FR biome " .. id)
			t:isTrue(Strings.hasKey("en", "biome." .. id), "EN biome " .. id)
		end
	end)
end
