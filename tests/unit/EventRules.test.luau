-- Unit tests for the pure Pluie de spores event state machine (timing, phases, multiplier, reward).

local EventRules = require("../../src/shared/Game/EventRules")

return function(t)
	t:test("trigger delay is deterministic, in 90..150 s for every seed", function()
		local config = EventRules.SPORE_RAIN
		t:equal(config.id, "SporeRain")
		t:equal(config.name, "Pluie de spores")
		t:equal(config.warningSeconds, 5)
		t:equal(config.activeSeconds, 60)
		t:equal(config.endingSeconds, 3)
		t:equal(config.multiplier, 2)
		t:equal(config.multiplierResource, "Sporange")
		t:equal(config.rewardThreshold, 5)
		t:equal(config.rewardResource, "SeveCristalline")
		t:equal(config.rewardAmount, 1)

		local seen = {}
		for seed = -5, 200 do
			local delay = EventRules.triggerDelay(seed)
			t:isTrue(delay >= 90 and delay <= 150, "delay in 90..150")
			t:equal(delay, EventRules.triggerDelay(seed), "same seed, same delay")
			t:equal(delay % 1, 0, "whole seconds")
			seen[delay] = true
		end
		t:equal(EventRules.triggerDelay(0), 90)
		t:equal(EventRules.triggerDelay(60), 150)
		t:equal(EventRules.triggerDelay(61), 90)
		local distinct = 0
		for _ in seen do
			distinct += 1
		end
		t:isTrue(distinct > 20, "delay varies with the seed")
		t:equal(EventRules.triggerDelay(0 / 0), 90, "NaN seed falls back to 0")
		t:equal(EventRules.triggerDelay(12.9), 102, "floors fractional seeds")
	end)

	t:test("state machine: Idle -> Warning -> Active -> Ending -> Idle", function()
		local state = EventRules.new(0)
		t:equal(state.eventId, "SporeRain")
		t:equal(state.phase, "Idle")
		t:equal(state.remaining, 90)
		t:equal(state.triggerDelay, 90)
		t:isFalse(state.finished)
		t:equal(EventRules.harvestMultiplier(state, "Sporange"), 1)
		t:equal(EventRules.harvestMultiplier(nil, "Sporange"), 1)

		t:isNil(EventRules.step(state, 0))
		t:isNil(EventRules.step(state, -3))
		t:equal(state.remaining, 90, "zero or negative dt does nothing")

		t:isNil(EventRules.step(state, 89.5))
		t:equal(state.phase, "Idle")
		t:isTrue(math.abs(state.remaining - 0.5) < 1e-9)
		t:equal(EventRules.step(state, 0.5), "Warning")
		t:equal(state.phase, "Warning")
		t:equal(state.remaining, 5)
		t:equal(EventRules.harvestMultiplier(state, "Sporange"), 1, "no multiplier during the warning")

		t:isNil(EventRules.step(state, 4))
		t:equal(state.remaining, 1)
		t:equal(EventRules.step(state, 1), "Active")
		t:equal(state.phase, "Active")
		t:equal(state.remaining, 60)
		t:equal(EventRules.harvestMultiplier(state, "Sporange"), 2, "Sporange doubled during Active")
		t:equal(EventRules.harvestMultiplier(state, "BoisDeSylve"), 1, "other resources unchanged")
		t:equal(EventRules.harvestMultiplier(state, "SeveCristalline"), 1)

		t:isNil(EventRules.step(state, 59.5))
		t:isTrue(math.abs(state.remaining - 0.5) < 1e-9)
		t:equal(EventRules.step(state, 0.5), "Ending")
		t:equal(state.phase, "Ending")
		t:equal(state.remaining, 3)
		t:equal(EventRules.harvestMultiplier(state, "Sporange"), 1, "multiplier stops at Ending")

		t:isNil(EventRules.step(state, 2.5))
		t:equal(EventRules.step(state, 0.5), "Idle")
		t:equal(state.phase, "Idle")
		t:isTrue(state.finished)
		t:equal(state.remaining, 0)
		t:isNil(EventRules.step(state, 100), "a finished event does not trigger again")
		t:equal(state.phase, "Idle")
		t:isTrue(math.abs(state.elapsed - 158) < 1e-6, "90 + 5 + 60 + 3 seconds elapsed")
	end)

	t:test("large dt crosses several phases and reward threshold is 5 harvests", function()
		local state = EventRules.new(0)
		t:equal(EventRules.step(state, 1000), "Idle", "last transition of the chain is Idle")
		t:isTrue(state.finished)
		t:equal(state.phase, "Idle")
		t:equal(state.remaining, 0)
		t:isTrue(math.abs(state.elapsed - 158) < 1e-6)

		t:equal(EventRules.rewardAmount(0), 0)
		t:equal(EventRules.rewardAmount(4), 0)
		t:equal(EventRules.rewardAmount(5), 1)
		t:equal(EventRules.rewardAmount(12), 1)
		t:equal(EventRules.rewardAmount(-2), 0)
	end)
end
