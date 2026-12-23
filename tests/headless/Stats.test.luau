-- Headless tests for the wiring of train stats (TrainRules) into the game loop:
-- harvest yield bonus, cargo (soute) capacity from the active train, travel speed factor,
-- and profile stats persistence.

local Harness = require("./ServerHarness")

local function near(actual: number, expected: number, tolerance: number?): boolean
	return math.abs(actual - expected) <= (tolerance or 0.01)
end

local function hasNotification(harness, player, pattern)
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
	for _, player in players do
		harness:moveNear(player, board)
	end
	harness:trigger(harness:prompt(board), players[1])
end

local function reachIsland(harness)
	harness:advanceUntilPhase("Travel", 10)
	return harness:advanceUntilPhase("Exploring", 20)
end

local function keyOf(player): string
	return "Player_" .. tostring(player.UserId)
end

return function(t)
	t:test("T0 harvest stores 10 units per hit in the profile and updates stats", function()
		local h = Harness.new({ players = { "Alice", "Bob" } })
		local alice = h.players[1]
		local key = keyOf(alice)
		depart(h, { alice, h.players[2] })
		local travelTime = reachIsland(h)
		t:isTrue(travelTime > 9.5 and travelTime < 10.6, "T0 travel stays about 10 s")

		local node = h.island:FindFirstChild("Node_BoisDeSylve")
		h:moveNear(alice, node)
		h:advance(0.3)
		h:clearNotifications(alice)
		h:trigger(h:prompt(node), alice)
		t:equal(node:GetAttribute("HitsLeft"), 2)
		t:equal(h:stat(alice, "Éclats"), 1)
		t:isTrue(hasNotification(h, alice, "(+1 Éclats)"), "existing Éclats message kept")
		t:isTrue(hasNotification(h, alice, "+10 Bois de Sylve"), "resource yield shown")

		local profile = h.context.trainRuntime:getProfile(key)
		t:equal(profile.resources.BoisDeSylve, 10, "T0 base yield is 10 units")
		t:equal(profile.stats.harvests, 1)
		t:equal(profile.stats.chests, 0)

		local chest = h.island:FindFirstChild("Chest")
		h:moveNear(alice, chest)
		h:advance(0.3)
		h:trigger(h:prompt(chest), alice)
		t:equal(profile.stats.chests, 1, "chest stat persisted in the profile")
		t:equal(h:stat(alice, "Coffres"), 1)
	end)

	t:test("T5 chief train travels faster, yields +50 % and caps cargo at 550", function()
		local h = Harness.new({ players = { "Alice", "Bob" } })
		local alice = h.players[1]
		local key = keyOf(alice)

		-- Prepare the chief profile before departure: T5 locomotive + Stockage N3 (cargo 550).
		local updated = h.context.trainRuntime:updateProfile(key, function(profile)
			profile.locomotive.tier = 5
			profile.wagons.stockage = { owned = true, level = 3 }
		end)
		t:isTrue(updated, "profile updated before departure")

		depart(h, { alice, h.players[2] })
		h:advanceUntilPhase("Travel", 10)
		t:equal(h.train:GetAttribute("Tier"), 5)
		t:equal(h.train:GetAttribute("CargoCapacity"), 550)
		t:isTrue(near(h.train:GetAttribute("YieldBonusPercent"), 50))
		t:isTrue(near(h.train:GetAttribute("TravelFactor"), 0.6))

		-- T5 travel factor 0.6: 600 studs at 100 studs/s = 6 s instead of 10 s.
		local travelTime = h:advanceUntilPhase("Exploring", 15)
		t:isTrue(travelTime > 5.4 and travelTime < 6.8, string.format("T5 travel about 6 s, got %.2f", travelTime))
		t:isTrue(near(h.train.Root.Position.Z, h:attribute("RailLength")))

		-- T5 yield: 10 x 1.5 = 15 units per hit.
		local node = h.island:FindFirstChild("Node_BoisDeSylve")
		h:moveNear(alice, node)
		h:advance(0.3)
		h:clearNotifications(alice)
		h:trigger(h:prompt(node), alice)
		local profile = h.context.trainRuntime:getProfile(key)
		t:equal(profile.resources.BoisDeSylve, 15, "T5 +50 % yield")
		t:isTrue(hasNotification(h, alice, "+15 Bois de Sylve"))

		-- Fill the cargo to 540, then one T5 hit (15 units) only adds 10 and loses 5.
		h.context.trainRuntime:updateProfile(key, function(p)
			for resourceId in p.resources do
				p.resources[resourceId] = 0
			end
			p.resources.BoisDeSylve = 540
		end)
		h:wait(0.25)
		h:clearNotifications(alice)
		h:trigger(h:prompt(node), alice)
		profile = h.context.trainRuntime:getProfile(key)
		t:equal(profile.resources.BoisDeSylve, 550, "cargo caps at 550")
		t:equal(profile.stats.harvests, 2)
		t:isTrue(hasNotification(h, alice, "+10 Bois de Sylve"))
		t:isTrue(hasNotification(h, alice, "Soute pleine"), "surplus warning")
		t:isTrue(hasNotification(h, alice, "5 perdu"))

		-- Another hit on the full cargo adds nothing and loses all 15 units.
		h:wait(0.25)
		h:clearNotifications(alice)
		h:trigger(h:prompt(node), alice)
		profile = h.context.trainRuntime:getProfile(key)
		t:equal(profile.resources.BoisDeSylve, 550)
		t:isTrue(hasNotification(h, alice, "Soute pleine, 15 perdus"))
		t:equal(node:GetAttribute("HitsLeft"), 0, "node still depletes when the cargo is full")
		t:equal(h:stat(alice, "Éclats"), 3, "Éclats leaderstat still counts hits")

		-- Return also uses the T5 speed factor: 600 studs back in about 6 s.
		local board = h.island:FindFirstChild("ReturnBoard")
		h:moveNear(alice, board)
		h:advance(0.3)
		h:trigger(h:prompt(board), alice)
		t:equal(h:phase(), "Returning")
		local backTime = h:advanceUntilPhase("Station", 15)
		t:isTrue(backTime > 5.4 and backTime < 6.8, string.format("T5 return about 6 s, got %.2f", backTime))
	end)
end
