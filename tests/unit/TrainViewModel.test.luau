-- Unit tests for the pure TrainScreen v0 view model.

local TrainViewModel = require("../../src/shared/Game/TrainViewModel")
local Strings = require("../../src/shared/UI/Strings")

local function contains(lines: { string }, expected: string): boolean
	for _, line in lines do
		if line == expected then
			return true
		end
	end
	return false
end

return function(t)
	t:test("empty snapshot falls back to the T0 default train", function()
		local view = TrainViewModel.fromSnapshot(nil)
		t:equal(view.title, "Mon train")
		t:equal(view.subtitle, "Palier T0 — Vapeur de Bois")
		t:equal(view.status, "À quai — prêt au départ")
		t:equal(#view.stats, 5)
		t:isTrue(contains(view.stats, "Palier T0 · Vapeur de Bois"))
		t:isTrue(contains(view.stats, "Soute : 150"))
		t:isTrue(contains(view.stats, "Rendement : +0 %"))
		t:isTrue(contains(view.stats, "Trajet : base"))
		t:isTrue(contains(view.stats, "Wagons : 0 / 3"))
		t:equal(#view.wagonLines, 0)
		t:isTrue(type(view.hint) == "string" and #view.hint > 0)
	end)

	t:test("full train attributes and wagons are formatted in car order", function()
		local view = TrainViewModel.fromSnapshot({
			tier = 2,
			tierName = "Éclat d'Ambre",
			maxWagons = 5,
			wagonCount = 3,
			cargoCapacity = 310,
			yieldBonusPercent = 20,
			travelFactor = 0.85,
			phase = "Exploring",
			wagons = {
				{ name = "Maison", level = 1 },
				{ name = "Stockage", level = 3 },
				{ name = "Atelier", level = 2 },
			},
		})
		t:equal(view.subtitle, "Palier T2 — Éclat d'Ambre")
		t:equal(view.status, "À l'arrêt sur l'île")
		t:isTrue(contains(view.stats, "Palier T2 · Éclat d'Ambre"))
		t:isTrue(contains(view.stats, "Soute : 310"))
		t:isTrue(contains(view.stats, "Rendement : +20 %"))
		t:isTrue(contains(view.stats, "Trajet : −15 %"))
		t:isTrue(contains(view.stats, "Wagons : 3 / 5"))
		t:equal(#view.wagonLines, 3)
		t:equal(view.wagonLines[1].text, "1. Maison — N1")
		t:equal(view.wagonLines[2].text, "2. Stockage — N3")
		t:equal(view.wagonLines[3].text, "3. Atelier — N2")
		t:equal(view.wagonLines[2].index, 2)
		t:equal(view.wagonLines[2].name, "Stockage")
		t:equal(view.wagonLines[2].level, 3)
	end)

	t:test("phases show the matching status, including locked actions on the move", function()
		local function status(phase: string): string
			return TrainViewModel.fromSnapshot({ phase = phase }).status
		end
		t:equal(status("Travel"), "En route — actions bloquées")
		t:equal(status("Returning"), "Retour vers la gare — actions bloquées")
		t:equal(status("Exploring"), "À l'arrêt sur l'île")
		t:equal(status("Boarding"), "Embarquement en cours")
		t:equal(status("Station"), "À quai — prêt au départ")
		t:equal(status("Unknown"), "À quai — prêt au départ")
	end)

	t:test("missing tier attributes fall back to the GDD tier table", function()
		local t4 = TrainViewModel.fromSnapshot({ tier = 4 })
		t:equal(t4.subtitle, "Palier T4 — Aile d'Éther")
		t:isTrue(contains(t4.stats, "Soute : 310"))
		t:isTrue(contains(t4.stats, "Rendement : +40 %"))
		t:isTrue(contains(t4.stats, "Trajet : −35 %"))
		t:isTrue(contains(t4.stats, "Wagons : 0 / 6"))

		local t5 = TrainViewModel.fromSnapshot({ tier = 5 })
		t:equal(t5.subtitle, "Palier T5 — Block Express Originel")
		t:isTrue(contains(t5.stats, "Soute : 350"))
		t:isTrue(contains(t5.stats, "Trajet : −40 %"))

		local t2 = TrainViewModel.fromSnapshot({ tier = 2 })
		t:isTrue(contains(t2.stats, "Soute : 230"))
		t:isTrue(contains(t2.stats, "Trajet : −15 %"))
		t:equal(TrainViewModel.fromSnapshot({ tier = 99 }).subtitle, "Palier T5 — Block Express Originel")
		t:equal(TrainViewModel.fromSnapshot({ tier = -3 }).subtitle, "Palier T0 — Vapeur de Bois")
		t:equal(TrainViewModel.fromSnapshot({ tier = 0 / 0 }).subtitle, "Palier T0 — Vapeur de Bois")
	end)

	t:test("invalid wagons and values are sanitized, wagonCount covers an empty list", function()
		local view = TrainViewModel.fromSnapshot({
			tier = 3,
			wagonCount = 4,
			maxWagons = 99,
			wagons = {
				{ name = "Jardin", level = 9 },
				{ level = 0 },
				"not a wagon",
				{ name = "Exposition", level = -2 },
			},
		})
		t:equal(#view.wagonLines, 3)
		t:equal(view.wagonLines[1].text, "1. Jardin — N3")
		t:equal(view.wagonLines[2].text, "2. Wagon — N1")
		t:equal(view.wagonLines[3].text, "3. Exposition — N1")
		t:isTrue(contains(view.stats, "Wagons : 3 / 6"))

		local counted = TrainViewModel.fromSnapshot({ tier = 1, wagonCount = 4, maxWagons = 4 })
		t:isTrue(contains(counted.stats, "Wagons : 4 / 4"))
		t:isTrue(contains(counted.stats, "Trajet : −10 %"))
	end)

	t:test("English translations cover tiers, stats, phases, wagons and hints", function()
		local function en(key: string, vars: { [string]: any }?): string
			return Strings.translate("en", key, vars)
		end
		local view = TrainViewModel.fromSnapshot({
			tier = 2,
			tierName = "Éclat d'Ambre",
			maxWagons = 5,
			cargoCapacity = 310,
			yieldBonusPercent = 20,
			travelFactor = 0.85,
			phase = "Travel",
			wagons = {
				{ name = "Maison", level = 1 },
				{ name = "Stockage", level = 3 },
				{ name = "Atelier", level = 2 },
			},
		}, en)
		t:equal(view.title, "My train")
		t:equal(view.subtitle, "Tier T2 — Amber Shard")
		t:equal(view.status, "Under way — actions locked")
		t:equal(view.hint, "Press T or the Train button to close")
		t:isTrue(contains(view.stats, "Tier T2 · Amber Shard"))
		t:isTrue(contains(view.stats, "Cargo: 310"))
		t:isTrue(contains(view.stats, "Yield: +20%"))
		t:isTrue(contains(view.stats, "Trip: −15%"))
		t:isTrue(contains(view.stats, "Wagons: 3 / 5"))
		t:equal(view.wagonLines[1].text, "1. House — Lv.1")
		t:equal(view.wagonLines[2].text, "2. Storage — Lv.3")
		t:equal(view.wagonLines[3].text, "3. Workshop — Lv.2")
		t:equal(TrainViewModel.fromSnapshot({ phase = "Exploring" }, en).status, "Stopped on the island")
		local empty = TrainViewModel.fromSnapshot(nil, en)
		t:equal(empty.status, "At the station — ready to depart")
		t:isTrue(contains(empty.stats, "Tier T0 · Wood Steam"))
		t:isTrue(contains(empty.stats, "Trip: base"))
	end)
end
