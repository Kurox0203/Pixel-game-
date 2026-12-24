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
		t:isTrue(#frKeys >= 180, "dictionary has all phase 8 strings")
		t:deepEqual(enKeys, frKeys)
		for _, key in frKeys do
			local fr = Strings.FR[key]
			local en = Strings.EN[key]
			t:isTrue(type(fr) == "string" and #fr > 0, "FR text for " .. key)
			t:isTrue(type(en) == "string" and #en > 0, "EN text for " .. key)
			t:deepEqual(placeholders(en), placeholders(fr), "placeholders for " .. key)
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
