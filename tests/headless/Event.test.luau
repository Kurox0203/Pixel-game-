-- Headless tests for the Forêt event (Pluie de spores): deterministic timing, island attributes,
-- ambience, Sporange x2 yield during Active, cooperative 5-harvest reward and cargo cap.

local Harness = require("./ServerHarness")

-- Expedition 1 seed = 1 * 7919 + 17 = 7936; 7936 % 61 = 6, so trigger delay = 90 + 6 = 96.
local DEFAULT_DELAY = 96

local function hasNotification(harness, player, pattern): boolean
	for _, entry in harness:notifications(player) do
		local text = if entry.payload ~= nil then entry.payload.text else nil
		if text ~= nil and string.find(text, pattern, 1, true) ~= nil then
			return true
		end
	end
	return false
end

local function depart(harness, players)
	local board = harness.station:FindFirstChild("DepartureBoard")
	harness:moveNear(players[1], board)
	harness:trigger(harness:prompt(board), players[1])
end

local function reachIsland(harness)
	harness:advanceUntilPhase("Travel", 35)
	harness:advanceUntilPhase("Exploring", 20)
end

local function profileOf(harness, player): any
	return harness.context.trainRuntime:getProfile("Player_" .. tostring(player.UserId))
end

local function cargoTotal(profile): number
	local total = 0
	for _, value in profile.resources do
		total += value
	end
	return total
end

local function mine(harness, player, nodeName: string, hits: number)
	local node = harness.island:FindFirstChild(nodeName)
	harness:moveNear(player, node)
	harness:advance(0.3)
	for _ = 1, hits do
		harness:wait(1.25) -- respect the T0 maillet hold (1.2 s)
		harness:trigger(harness:prompt(node), player)
	end
end

local function waitForEventPhase(harness, phase: string, maxSeconds: number?): number
	return harness:advanceUntil(function()
		return harness.island:GetAttribute("EventPhase") == phase
	end, maxSeconds or 120, "event phase " .. phase)
end

return function(t)
	t:test("spore rain schedules deterministically and walks Idle -> Warning -> Active", function()
		local h = Harness.new({ players = { "Alice" } })
		local alice = h.players[1]
		local island = h.island
		t:equal(DEFAULT_DELAY, 96)
		t:equal(island:GetAttribute("EventId"), "SporeRain")
		t:equal(island:GetAttribute("EventName"), "Pluie de spores")
		t:equal(island:GetAttribute("EventPhase"), "Idle")
		t:equal(island:GetAttribute("EventMultiplier"), 1)
		t:equal(island:GetAttribute("EventHarvestCount"), 0)
		t:equal(island:GetAttribute("EventRewardThreshold"), 5)
		t:equal(island:GetAttribute("EventTriggerDelay"), 0, "no schedule before arrival")
		t:equal(island:GetAttribute("AmbientMood"), "Clear")

		depart(h, { alice })
		reachIsland(h)
		t:equal(island:GetAttribute("EventTriggerDelay"), DEFAULT_DELAY)
		t:equal(island:GetAttribute("EventPhase"), "Idle")
		local remaining = island:GetAttribute("EventRemaining")
		t:isTrue(remaining > DEFAULT_DELAY - 1 and remaining <= DEFAULT_DELAY)
		t:equal(island:GetAttribute("AmbientMood"), "Clear")
		t:equal(island:GetAttribute("SoundAmbience"), "forest_day")
		t:equal(island:GetAttribute("SporeRain"), false)

		h:clearNotifications(alice)
		local toWarning = waitForEventPhase(h, "Warning", 110)
		t:isTrue(toWarning >= DEFAULT_DELAY - 1 and toWarning <= DEFAULT_DELAY + 0.5, "warning near 96 s")
		t:equal(island:GetAttribute("AmbientMood"), "SporeWarning")
		t:equal(island:GetAttribute("FogDensity"), 0.15)
		t:equal(island:GetAttribute("ParticleMode"), "Pollen")
		t:equal(island:GetAttribute("SoundAmbience"), "forest_warning")
		t:equal(island:GetAttribute("SporeRain"), false)
		t:equal(island:GetAttribute("EventMultiplier"), 1)
		local warningRemaining = island:GetAttribute("EventRemaining")
		t:isTrue(warningRemaining > 0 and warningRemaining <= 5)
		t:isTrue(hasNotification(h, alice, "Alerte : une Pluie de spores approche dans 5 s."))

		h:clearNotifications(alice)
		local toActive = waitForEventPhase(h, "Active", 10)
		t:isTrue(toActive >= 4.5 and toActive <= 5.5, "warning lasts 5 s")
		t:equal(island:GetAttribute("AmbientMood"), "SporeRain")
		t:equal(island:GetAttribute("FogDensity"), 0.35)
		t:equal(island:GetAttribute("ParticleMode"), "Spores")
		t:equal(island:GetAttribute("SoundAmbience"), "forest_spore_rain")
		t:equal(island:GetAttribute("SporeRain"), true)
		t:equal(island:GetAttribute("EventMultiplier"), 2)
		local activeRemaining = island:GetAttribute("EventRemaining")
		t:isTrue(activeRemaining > 55 and activeRemaining <= 60)
		t:isTrue(hasNotification(h, alice, "Pluie de spores ! Rendement des Sporange ×2 pendant 60 s."))
	end)

	t:test("active event doubles Sporange, counts cooperative harvests and rewards 5 hits", function()
		local h = Harness.new({ players = { "Alice", "Bob" } })
		local alice, bob = h.players[1], h.players[2]
		local island = h.island
		depart(h, { alice })
		reachIsland(h)
		waitForEventPhase(h, "Active", 110)
		t:equal(island:GetAttribute("EventMultiplier"), 2)

		-- Sporange x2 in a 2-player convoy (+5 %): 10 x 1.05 x 2 = 21 per hit, 3 hits = 63.
		h:clearNotifications(alice)
		mine(h, alice, "Node_Sporange", 3)
		local aliceProfile = profileOf(h, alice)
		t:equal(aliceProfile.resources.Sporange, 63, "Sporange yield doubled during Active (+5 % convoy)")
		t:equal(h:stat(alice, "Éclats"), 3)
		t:equal(island:GetAttribute("EventHarvestCount"), 3)
		t:isTrue(hasNotification(h, alice, "Sporange : 1/3 (+1 Éclats)"))
		t:isTrue(hasNotification(h, alice, "+21 Sporange"))

		-- Bob's Bois de Sylve is not doubled: 2 hits x 11 = 22 (+5 % convoy); cooperative count = 5.
		h:clearNotifications(bob)
		mine(h, bob, "Node_BoisDeSylve", 2)
		local bobProfile = profileOf(h, bob)
		t:equal(bobProfile.resources.BoisDeSylve, 22, "non-Sporange resources keep the base yield (+convoy)")
		t:equal(h:stat(bob, "Éclats"), 2)
		t:equal(island:GetAttribute("EventHarvestCount"), 5)
		t:isTrue(hasNotification(h, bob, "+11 Bois de Sylve"))

		-- End of Active: both players receive 1 Sève Cristalline (5 cooperative harvests).
		h:clearNotifications(alice)
		h:clearNotifications(bob)
		local toEnding = waitForEventPhase(h, "Ending", 70)
		t:isTrue(toEnding > 45 and toEnding <= 61, "Active lasts 60 s")
		aliceProfile = profileOf(h, alice)
		bobProfile = profileOf(h, bob)
		t:equal(aliceProfile.resources.SeveCristalline, 1, "Alice rewarded")
		t:equal(bobProfile.resources.SeveCristalline, 1, "Bob rewarded (cooperative)")
		t:isTrue(hasNotification(h, alice, "Pluie de spores terminée : +1 Sève Cristalline."))
		t:isTrue(hasNotification(h, bob, "Pluie de spores terminée : +1 Sève Cristalline."))
		t:equal(island:GetAttribute("EventPhase"), "Ending")
		t:equal(island:GetAttribute("EventMultiplier"), 1)
		t:equal(island:GetAttribute("EventHarvestCount"), 5)
		t:equal(island:GetAttribute("AmbientMood"), "SporeFade")
		t:equal(island:GetAttribute("SporeRain"), false)
		t:equal(island:GetAttribute("SoundAmbience"), "forest_day")

		-- Ending -> Idle after 3 s; harvests after the event are back to normal.
		local toIdle = waitForEventPhase(h, "Idle", 10)
		t:isTrue(toIdle >= 2.5 and toIdle <= 3.5, "Ending lasts 3 s")
		t:equal(island:GetAttribute("EventRemaining"), 0)
		t:equal(island:GetAttribute("EventMultiplier"), 1)
		t:equal(island:GetAttribute("AmbientMood"), "Clear")
		t:equal(island:GetAttribute("ParticleMode"), "None")
		t:equal(island:GetAttribute("SporeRain"), false)
		t:isTrue(h:prompt(island:FindFirstChild("Node_Sporange")).Enabled == false, "Sporange node depleted")

		mine(h, bob, "Node_FibreDeMousse", 1)
		t:equal(profileOf(h, bob).resources.FibreDeMousse, 11, "yield back to normal (+convoy) after the event")
		t:equal(island:GetAttribute("EventHarvestCount"), 5, "post-event harvests are not counted")
	end)

	t:test("under 5 harvests during Active gives no reward", function()
		local h = Harness.new({ players = { "Alice" } })
		local alice = h.players[1]
		local island = h.island
		depart(h, { alice })
		reachIsland(h)
		waitForEventPhase(h, "Active", 110)

		h:clearNotifications(alice)
		mine(h, alice, "Node_FibreDeMousse", 3)
		h:wait(0.25)
		mine(h, alice, "Node_Sporange", 1)
		local profile = profileOf(h, alice)
		t:equal(profile.resources.FibreDeMousse, 30)
		t:equal(profile.resources.Sporange, 20, "doubled")
		t:equal(island:GetAttribute("EventHarvestCount"), 4)
		t:equal(profile.resources.SeveCristalline, 0)

		h:clearNotifications(alice)
		waitForEventPhase(h, "Ending", 70)
		profile = profileOf(h, alice)
		t:equal(profile.resources.SeveCristalline, 0, "4 harvests is under the threshold of 5")
		t:isTrue(hasNotification(h, alice, "Pluie de spores terminée."))
		t:isFalse(hasNotification(h, alice, "+1 Sève Cristalline"))
	end)

	t:test("full cargo loses the event reward with a warning", function()
		local h = Harness.new({ players = { "Alice" } })
		local alice = h.players[1]
		local island = h.island
		depart(h, { alice })
		reachIsland(h)
		waitForEventPhase(h, "Active", 110)

		h.context.trainRuntime:updateProfile("Player_" .. tostring(alice.UserId), function(profile)
			for resourceId in profile.resources do
				profile.resources[resourceId] = 0
			end
			profile.resources.BoisDeSylve = 150
		end)

		mine(h, alice, "Node_Sporange", 3)
		h:wait(0.25)
		mine(h, alice, "Node_FibreDeMousse", 2)
		t:equal(island:GetAttribute("EventHarvestCount"), 5)
		local profile = profileOf(h, alice)
		t:equal(cargoTotal(profile), 150, "cargo capped during the event too")
		t:equal(profile.resources.SeveCristalline, 0)

		h:clearNotifications(alice)
		waitForEventPhase(h, "Ending", 70)
		profile = profileOf(h, alice)
		t:equal(profile.resources.SeveCristalline, 0, "full cargo loses the Sève reward")
		t:equal(cargoTotal(profile), 150)
		t:isTrue(hasNotification(h, alice, "soute pleine, récompense perdue"))
	end)
end
