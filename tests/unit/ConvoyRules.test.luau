local ConvoyRules = require("../../src/shared/Game/ConvoyRules")

return function(t)
	t:test("convoy bonus: +5 % per passenger, solo keeps +0 %, cap +25 %", function()
		t:equal(ConvoyRules.MAX_MEMBERS, 8)
		t:equal(ConvoyRules.BOARDING_SECONDS, 30)
		t:equal(ConvoyRules.EMERGENCY_RETURN_SECONDS, 8)
		t:equal(ConvoyRules.passengerCount(0), 0)
		t:equal(ConvoyRules.passengerCount(1), 0)
		t:equal(ConvoyRules.passengerCount(2), 1)
		t:equal(ConvoyRules.passengerCount(8), 7)
		t:equal(ConvoyRules.passengerCount(99), 7, "passengers are capped at 7")
		t:equal(ConvoyRules.convoyBonusPercent(0), 0)
		t:equal(ConvoyRules.convoyBonusPercent(1), 0, "solo is never penalised")
		t:equal(ConvoyRules.convoyBonusPercent(2), 5)
		t:equal(ConvoyRules.convoyBonusPercent(3), 10)
		t:equal(ConvoyRules.convoyBonusPercent(4), 15)
		t:equal(ConvoyRules.convoyBonusPercent(5), 20)
		t:equal(ConvoyRules.convoyBonusPercent(6), 25)
		t:equal(ConvoyRules.convoyBonusPercent(7), 25, "cap at +25 %")
		t:equal(ConvoyRules.convoyBonusPercent(8), 25, "cap holds at 8 players")
		t:equal(ConvoyRules.convoyBonusPercent("bad"), 0)
	end)

	t:test("yield bonuses stack additively before rounding", function()
		t:equal(ConvoyRules.totalYieldBonus(50, 1), 50)
		t:equal(ConvoyRules.totalYieldBonus(50, 2), 55)
		t:equal(ConvoyRules.totalYieldBonus(50, 4), 65)
		t:equal(ConvoyRules.totalYieldBonus(50, 8), 75, "T5 + cap 25")
		t:equal(ConvoyRules.totalYieldBonus(-10, 2), 5)
		t:equal(ConvoyRules.totalYieldBonus("bad", 4), 15)
	end)

	t:test("member count clamp and departure option sanitization", function()
		t:equal(ConvoyRules.clampMembers(0), 1)
		t:equal(ConvoyRules.clampMembers(3), 3)
		t:equal(ConvoyRules.clampMembers(12), 8)
		t:equal(ConvoyRules.clampMembers(nil), 1)

		local defaults = ConvoyRules.sanitizeOptions(nil)
		t:equal(defaults.biomeId, "Foret")
		t:equal(defaults.openToAll, true)
		t:equal(defaults.immediate, false)

		local custom = ConvoyRules.sanitizeOptions({
			biomeId = "Desert",
			openToAll = false,
			immediate = true,
		})
		t:equal(custom.biomeId, "Desert")
		t:equal(custom.openToAll, false)
		t:equal(custom.immediate, true)

		local forged = ConvoyRules.sanitizeOptions({
			biomeId = 42,
			openToAll = "yes",
			immediate = 1,
		}, "Foret")
		t:equal(forged.biomeId, "Foret", "non-string biome falls back")
		t:equal(forged.openToAll, true, "non-boolean openToAll falls back to true")
		t:equal(forged.immediate, false, "only boolean true means immediate")
	end)

	t:test("ETA formatting is rounded up and never negative", function()
		t:equal(ConvoyRules.formatEta(0), "0 s")
		t:equal(ConvoyRules.formatEta(1.2), "2 s")
		t:equal(ConvoyRules.formatEta(8), "8 s")
		t:equal(ConvoyRules.formatEta(12.01), "13 s")
		t:equal(ConvoyRules.formatEta(-5), "0 s")
		t:equal(ConvoyRules.formatEta("bad"), "0 s")
	end)
end
