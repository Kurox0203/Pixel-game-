-- Headless end-to-end tests for phase 7 multijoueur (GDD part 2 § 7):
-- departure board, 30 s boarding or immediate departure, open convoy / join prompt, rights,
-- 2/4/8-player convoys, +5 % per passenger capped +25 %, personal gains, cooperative counters,
-- passenger disconnects, chief emergency return (8 s), late joiner, abort when everyone leaves,
-- simulated remote latency and station quays 1..8.

local Harness = require("./ServerHarness")

local function keyOf(player): string
	return "Player_" .. tostring(player.UserId)
end

local function profileOf(h, player): any
	return h.context.trainRuntime:getProfile(keyOf(player))
end

local function hasNotification(h, player, pattern): boolean
	for _, entry in h:notifications(player) do
		local text = if entry.payload ~= nil then entry.payload.text else nil
		if text ~= nil and string.find(text, pattern, 1, true) ~= nil then
			return true
		end
	end
	return false
end

local function near(actual, x, y, z, tolerance): boolean
	local limit = tolerance or 0.01
	return math.abs(actual.X - x) <= limit and math.abs(actual.Y - y) <= limit and math.abs(actual.Z - z) <= limit
end

local function departBoard(h): any
	return h.station:FindFirstChild("DepartureBoard")
end

local function departPrompt(h): any
	return h:prompt(departBoard(h))
end

local function departDefault(h, player)
	local board = departBoard(h)
	h:moveNear(player, board)
	h:trigger(departPrompt(h), player)
end

local function departImmediate(h, chief, options)
	h:moveNear(chief, departBoard(h))
	local payload = options or {}
	payload.biomeId = payload.biomeId or "Foret"
	payload.openToAll = if payload.openToAll ~= nil then payload.openToAll else true
	payload.immediate = true
	h:fireRemote(chief, "DepartRequest", payload)
end

local function mine(h, player, nodeName)
	local node = h.island:FindFirstChild(nodeName)
	assert(node ~= nil, "missing node " .. nodeName)
	h:moveNear(player, node)
	h:advance(0.3)
	h:wait(1.25)
	h:trigger(h:prompt(node), player)
end

local function returnToStation(h, chief)
	local board = h.island:FindFirstChild("ReturnBoard")
	h:moveNear(chief, board)
	h:advance(0.3)
	h:trigger(h:prompt(board), chief)
	h:advanceUntilPhase("Returning", 5)
	return h:advanceUntilPhase("Station", 20)
end

local function assertNoHandlerFailures(t, h)
	for _, entry in h.host.logs do
		if entry.source == "warn" then
			t:isFalse(string.find(entry.text, "handler failed", 1, true) ~= nil, "handler failure: " .. entry.text)
		end
		t:isFalse(string.find(entry.text, "bootstrap failed", 1, true) ~= nil, "bootstrap failure: " .. entry.text)
	end
end

return function(t)
	t:test("station has 8 quays, join prompt, 30 s boarding and immediate departure", function()
		local h = Harness.new({ players = { "Alice", "Bob" } })
		local alice, bob = h.players[1], h.players[2]
		t:equal(h.station:GetAttribute("QuayCount"), 8)
		t:isTrue(h.station:FindFirstChild("Quay") ~= nil)
		for number = 2, 8 do
			local quay = h.station:FindFirstChild("Quay_" .. tostring(number))
			t:isTrue(quay ~= nil, "quay " .. number .. " exists")
			t:equal(quay:GetAttribute("Number"), number)
			t:equal(quay:GetAttribute("ModuleType"), "StationModule")
			t:isTrue(quay:FindFirstChild("QuayFlag") ~= nil, "quay " .. number .. " has a fanion")
			t:isTrue(quay:FindFirstChild("QuayNumberBoard") ~= nil, "quay " .. number .. " has a number board")
		end
		local firstQuay = h.station:FindFirstChild("Quay")
		t:isTrue(firstQuay:FindFirstChild("QuayFlag") ~= nil and firstQuay:FindFirstChild("QuayNumberBoard") ~= nil)
		local board = departBoard(h)
		local joinPrompt = board:FindFirstChild("JoinConvoyPrompt")
		t:isTrue(joinPrompt ~= nil)
		t:equal(joinPrompt.ActionText, "Rejoindre le convoi")
		t:isFalse(joinPrompt.Enabled)
		local prompt = departPrompt(h)
		t:equal(prompt.ActionText, "Lancer le convoi")
		t:equal(prompt.ObjectText, "Tableau des départs")
		t:equal(h:attribute("ReturnEta"), 0)
		t:equal(h:attribute("ConvoyMembers"), 0)

		departDefault(h, alice)
		t:equal(h:phase(), "Boarding")
		t:equal(h:attribute("Countdown"), 30)
		t:equal(h:attribute("ConvoyMembers"), 2)
		t:equal(h:attribute("ConvoyPassengers"), 1)
		t:equal(h:attribute("ConvoyBonusPercent"), 5)
		t:equal(h:attribute("ChiefName"), "Alice")
		t:equal(h:attribute("TargetBiomeId"), "Foret")
		t:isFalse(prompt.Enabled, "departure board locked while boarded")
		t:equal(prompt.ActionText, "Convoi en voyage")
		t:isTrue(string.find(prompt.ObjectText, "Convoi en voyage — retour dans", 1, true) ~= nil)
		t:isTrue(joinPrompt.Enabled, "join prompt open during boarding")
		t:isTrue(hasNotification(h, alice, "Embarquement"))
		t:isTrue(hasNotification(h, bob, "Embarquement"))

		h:advanceUntilPhase("Travel", 35)
		t:equal(h:attribute("Countdown"), 0)
		t:isTrue(hasNotification(h, alice, "Le convoi part vers Forêt de Sylve"))
		h:advance(0.3)
		t:isTrue(h:attribute("ReturnEta") > 0, "return ETA is published during travel")
		t:isTrue(string.find(prompt.ObjectText, "Convoi en voyage — retour dans", 1, true) ~= nil)
		t:isTrue(string.find(prompt.ObjectText, " s", 1, true) ~= nil)
		h:advanceUntilPhase("Exploring", 20)
		h:advance(0.3)
		t:equal(h:attribute("ConvoyBonusPercent"), 5)
		assertNoHandlerFailures(t, h)
	end)

	t:test("late joiner stays at the station, sees the convoy status and is rejected after departure", function()
		local h = Harness.new({ players = { "Alice", "Bob" } })
		local alice = h.players[1]
		departImmediate(h, alice)
		t:equal(h:phase(), "Travel")
		h:advanceUntilPhase("Exploring", 20)
		h:advance(0.3)

		local charlie = h:addPlayer("Charlie")
		t:isTrue(hasNotification(h, charlie, "Convoi en voyage — retour dans"))
		local root = h:rootOf(charlie)
		local stationZ = root.Position.Z
		t:isTrue(stationZ < -15 and stationZ > -30, "late joiner stays near the station spawn")
		t:equal(h:attribute("ConvoyMembers"), 2, "late joiner is not added to the convoy")
		t:equal(h:attribute("CoopHarvests"), 0)
		t:equal(profileOf(h, charlie).stats.expeditions, 0)

		local board = departBoard(h)
		local prompt = departPrompt(h)
		t:isTrue(string.find(prompt.ObjectText, "Convoi en voyage — retour dans", 1, true) ~= nil)
		h:advance(0.3)
		t:isTrue(prompt.ObjectText ~= "Tableau des départs")

		-- Trying to board after departure is refused server-side with EXPEDITION_IN_PROGRESS.
		h:wait(0.25)
		h:clearNotifications(charlie)
		h:moveNear(charlie, board)
		h:fireRemote(charlie, "ConvoyJoin")
		t:isTrue(hasNotification(h, charlie, "EXPEDITION_IN_PROGRESS"))
		t:equal(h:attribute("ConvoyMembers"), 2)

		h:wait(0.25)
		h:clearNotifications(charlie)
		h:fireRemote(charlie, "DepartRequest", { biomeId = "Foret", immediate = true })
		t:isTrue(hasNotification(h, charlie, "EXPEDITION_IN_PROGRESS"))
		t:equal(h:phase(), "Exploring")

		-- A non-member cannot harvest or open chests on the shared island.
		local node = h.island:FindFirstChild("Node_BoisDeSylve")
		h:wait(0.25)
		h:clearNotifications(charlie)
		mine(h, charlie, "Node_BoisDeSylve")
		t:isTrue(hasNotification(h, charlie, "Tu ne fais pas partie de ce convoi."))
		t:equal(node:GetAttribute("HitsLeft"), 3)
		t:equal(profileOf(h, charlie).resources.BoisDeSylve, 0)

		returnToStation(h, alice)
		t:equal(h:phase(), "Station")
		t:equal(h:attribute("ConvoyMembers"), 0)
		t:equal(h:attribute("ReturnEta"), 0)
		t:equal(prompt.ObjectText, "Tableau des départs")
		t:isTrue(prompt.Enabled)
		t:equal(profileOf(h, charlie).stats.expeditions, 0)

		-- openToAll = false + immediate: only the chief leaves, other players stay where they are.
		h:wait(0.25)
		local beforeBob = root.Position
		departImmediate(h, h.players[2], { openToAll = false })
		t:equal(h:phase(), "Travel")
		t:equal(h:attribute("ConvoyMembers"), 1)
		t:equal(h:attribute("ConvoyBonusPercent"), 0)
		t:equal(h:attribute("ChiefName"), "Bob")
		h:advanceUntilPhase("Exploring", 20)
		t:isTrue(
			root.Position.X == beforeBob.X and root.Position.Z == beforeBob.Z,
			"non-member was never teleported into the train"
		)
		assertNoHandlerFailures(t, h)
	end)

	t:test("2, 4 and 8 player convoys: convoy bonus, personal gains and cooperative counters", function()
		local cases = {
			{ count = 2, bonus = 5, expectedYield = 11 },
			{ count = 4, bonus = 15, expectedYield = 12 },
			{ count = 8, bonus = 25, expectedYield = 13 },
		}
		for _, case in cases do
			local names = {}
			for index = 1, case.count do
				table.insert(names, "P" .. tostring(index))
			end
			local h = Harness.new({ players = names })
			local players = h.players
			local board = departBoard(h)
			for _, player in players do
				h:moveNear(player, board)
			end
			h:fireRemote(players[1], "DepartRequest", {
				biomeId = "Foret",
				openToAll = true,
				immediate = true,
			})
			t:equal(h:phase(), "Travel", case.count .. " players depart")
			t:equal(h:attribute("ConvoyMembers"), case.count)
			t:equal(h:attribute("ConvoyPassengers"), case.count - 1)
			t:equal(h:attribute("ConvoyBonusPercent"), case.bonus)
			t:equal(h:attribute("ChiefName"), "P1")
			t:isTrue(hasNotification(h, players[1], "Le convoi part vers Forêt de Sylve"))

			h:advanceUntilPhase("Exploring", 20)
			mine(h, players[1], "Node_BoisDeSylve")
			h:wait(0.25)
			mine(h, players[2], "Node_Sporange")
			if case.count == 8 then
				h:wait(0.25)
				mine(h, players[8], "Node_FibreDeMousse")
			end
			local expectedCoop = if case.count == 8 then 3 else 2
			t:equal(h:attribute("CoopHarvests"), expectedCoop, "shared cooperative harvest counter")

			local p1 = profileOf(h, players[1])
			local p2 = profileOf(h, players[2])
			t:equal(p1.resources.BoisDeSylve, case.expectedYield, "chief gets convoy yield at T0")
			t:equal(p1.resources.Sporange, 0, "chief keeps only personal gains")
			t:equal(p1.stats.harvests, 1)
			t:equal(p2.resources.Sporange, case.expectedYield, "passenger gets convoy yield at T0")
			t:equal(p2.resources.BoisDeSylve, 0, "passenger keeps only personal gains")
			t:equal(p2.stats.harvests, 1)
			if case.count == 8 then
				local p8 = profileOf(h, players[8])
				t:equal(p8.resources.FibreDeMousse, case.expectedYield)
				t:equal(p8.resources.BoisDeSylve, 0)
				t:equal(p8.stats.harvests, 1)
			end

			-- Chests are personal: each player opens their own copy, the counter is shared.
			h:wait(0.25)
			local chest = h.island:FindFirstChild("Chest")
			h:moveNear(players[2], chest)
			h:advance(0.3)
			h:trigger(h:prompt(chest), players[2])
			t:equal(h:attribute("CoopChests"), 1)
			t:isTrue(profileOf(h, players[2]).items.blueprints.Stockage == true)
			t:isFalse(p1.items.blueprints.Stockage == true, "chest loot does not leak to the chief")
			t:isTrue(p1.stats.chests == 0)
			t:equal(p2.stats.chests, 1)
			assertNoHandlerFailures(t, h)
		end
	end)

	t:test("open convoy false, JoinConvoy, chief/passenger rights, passenger leave keeps gains", function()
		local h = Harness.new({ players = { "Alice", "Bob", "Cara" } })
		local alice, bob, cara = h.players[1], h.players[2], h.players[3]
		local board = departBoard(h)
		for _, player in h.players do
			h:moveNear(player, board)
		end
		h:fireRemote(alice, "DepartRequest", { biomeId = "Foret", openToAll = false })
		t:equal(h:phase(), "Boarding")
		t:equal(h:attribute("Countdown"), 30)
		t:equal(h:attribute("ConvoyMembers"), 1, "only the chief boarded")
		t:equal(h:attribute("ConvoyBonusPercent"), 0)
		t:isTrue(h.context.boarding:canModifyTrain(alice))
		t:isFalse(h.context.boarding:canModifyTrain(bob), "passenger cannot modify the chief's train")

		local joinPrompt = h:joinPrompt()
		t:isTrue(joinPrompt.Enabled)
		-- Bob uses the join prompt, Cara uses the ConvoyJoin remote.
		h:moveNear(bob, board)
		h:trigger(joinPrompt, bob)
		t:equal(h:attribute("ConvoyMembers"), 2)
		t:equal(h:attribute("ConvoyBonusPercent"), 5)
		h:fireRemote(cara, "ConvoyJoin")
		t:equal(h:attribute("ConvoyMembers"), 3)
		t:equal(h:attribute("ConvoyBonusPercent"), 10)
		t:isFalse(h.context.boarding:canModifyTrain(cara))

		-- Joiners are teleported into a train slot.
		for _, player in { bob, cara } do
			local localPosition = h.train.Root.CFrame:PointToObjectSpace(h:rootPosition(player))
			t:isTrue(math.abs(localPosition.X) <= 3.5, player.Name .. " is inside a car")
			t:isTrue(math.abs(localPosition.Y) < 8)
		end

		-- After departure, joining is refused with EXPEDITION_IN_PROGRESS.
		h:advanceUntilPhase("Travel", 35)
		local dave = h:addPlayer("Dave")
		t:isTrue(hasNotification(h, dave, "Convoi en voyage — retour dans"))
		h:wait(0.25)
		h:clearNotifications(dave)
		h:fireRemote(dave, "ConvoyJoin")
		t:isTrue(hasNotification(h, dave, "EXPEDITION_IN_PROGRESS"))
		t:equal(h:attribute("ConvoyMembers"), 3)

		h:advanceUntilPhase("Exploring", 20)
		-- Harvest for Bob before he disconnects.
		mine(h, bob, "Node_BoisDeSylve")
		t:equal(profileOf(h, bob).resources.BoisDeSylve, 11, "3 players: +10 % convoy -> 11")
		t:equal(h:attribute("CoopHarvests"), 1)

		-- Passenger cannot trigger the return; only the chief can.
		local returnBoard = h.island:FindFirstChild("ReturnBoard")
		h:wait(0.25)
		h:clearNotifications(bob)
		h:moveNear(bob, returnBoard)
		h:advance(0.3)
		h:trigger(h:prompt(returnBoard), bob)
		t:equal(h:phase(), "Exploring")
		t:isTrue(hasNotification(h, bob, "Seul le chef de convoi peut déclencher le retour."))

		-- Passenger rights: the garden is read-only for passengers during a convoy.
		local gardenResult = h.context.garden.plant(cara, 1, "GraineDeSylve")
		t:isFalse(gardenResult.ok)
		t:equal(gardenResult.reason, "passenger_readonly")

		-- Bob disconnects: removed from the roster, bonus drops, his gains are already saved.
		h:wait(0.25)
		h:clearNotifications(alice)
		h.host:removePlayer(bob)
		t:equal(h:phase(), "Exploring")
		t:equal(h:attribute("ConvoyMembers"), 2)
		t:equal(h:attribute("ConvoyPassengers"), 1)
		t:equal(h:attribute("ConvoyBonusPercent"), 5)
		t:isTrue(hasNotification(h, alice, "Bob a quitté le convoi"))

		-- Cara now harvests with the reduced 2-player bonus (+5 % -> 11), not +10 %.
		h:wait(0.25)
		mine(h, cara, "Node_Sporange")
		t:equal(profileOf(h, cara).resources.Sporange, 11, "bonus recalculated after passenger left")
		t:equal(h:attribute("CoopHarvests"), 2)

		returnToStation(h, alice)
		t:equal(h:phase(), "Station")
		t:equal(h:attribute("ConvoyMembers"), 0)
		t:equal(profileOf(h, alice).stats.expeditions, 1)
		t:equal(profileOf(h, cara).stats.expeditions, 1)

		-- Reload Bob's saved profile from the store: his validated gains are still there.
		local bobKey = keyOf(bob)
		local loaded = h.context.trainRuntime:addPlayer(bobKey)
		t:isTrue(loaded, "saved profile can be reloaded after disconnect")
		local reloaded = h.context.trainRuntime:getProfile(bobKey)
		t:isTrue(reloaded ~= nil)
		t:equal(reloaded.resources.BoisDeSylve, 11, "passenger gains kept after disconnect")
		h.context.trainRuntime:removePlayer(bobKey)
		assertNoHandlerFailures(t, h)
	end)

	t:test("chief leaves during boarding: 8 s countdown then departure is cancelled at the station", function()
		local h = Harness.new({ players = { "Alice", "Bob" } })
		local alice, bob = h.players[1], h.players[2]
		departDefault(h, alice)
		t:equal(h:phase(), "Boarding")
		t:equal(h:attribute("ConvoyMembers"), 2)
		h:advance(5.0)
		t:equal(h:attribute("Countdown"), 25)
		h:clearNotifications(bob)
		h:wait(0.25)
		h.host:removePlayer(alice)
		t:equal(h:phase(), "Boarding")
		t:equal(h:attribute("EmergencyCountdown"), 8)
		t:equal(h:attribute("ConvoyMembers"), 1)
		t:isTrue(hasNotification(h, bob, "Le chef de convoi est parti"))
		t:isTrue(hasNotification(h, bob, "Retour d'urgence dans 8 s"))
		h:advance(4.0)
		t:equal(h:phase(), "Boarding")
		local remaining = h:attribute("EmergencyCountdown")
		t:isTrue(remaining > 0 and remaining <= 4, "emergency countdown is ticking during boarding")
		h:advanceUntilPhase("Station", 8)
		t:equal(h:phase(), "Station")
		t:equal(h:attribute("EmergencyCountdown"), 0)
		t:equal(h:attribute("ConvoyMembers"), 0)
		t:equal(h:attribute("Countdown"), 0)
		t:isTrue(near(h.train.Root.Position, 0, 5, 0))
		t:isTrue(hasNotification(h, bob, "départ annulé"))
		assertNoHandlerFailures(t, h)
	end)

	t:test("chief leaves on the island: 8 s countdown, emergency return and loot kept", function()
		local h = Harness.new({ players = { "Alice", "Bob" } })
		local alice, bob = h.players[1], h.players[2]
		departImmediate(h, alice)
		h:advanceUntilPhase("Exploring", 20)
		mine(h, bob, "Node_BoisDeSylve")
		t:equal(profileOf(h, bob).resources.BoisDeSylve, 11)
		h:clearNotifications(bob)
		h:wait(0.25)
		h.host:removePlayer(alice)
		t:equal(h:phase(), "Exploring")
		t:equal(h:attribute("EmergencyCountdown"), 8)
		t:equal(h:attribute("ConvoyMembers"), 1)
		t:isTrue(hasNotification(h, bob, "Retour d'urgence dans 8 s"))
		local toReturn = h:advanceUntilPhase("Returning", 10)
		t:isTrue(toReturn > 7.5 and toReturn <= 8.5, string.format("emergency return after 8 s, got %.2f", toReturn))
		t:equal(h:attribute("EmergencyCountdown"), 0)
		t:isTrue(hasNotification(h, bob, "Retour d'urgence : le convoi rentre"))
		t:equal(profileOf(h, bob).resources.BoisDeSylve, 11, "loot kept during emergency return")
		h:advanceUntilPhase("Station", 20)
		t:equal(h:phase(), "Station")
		t:equal(h:attribute("ConvoyMembers"), 0)
		t:isTrue(near(h.train.Root.Position, 0, 5, 0))
		t:equal(profileOf(h, bob).resources.BoisDeSylve, 11)
		t:equal(profileOf(h, bob).stats.expeditions, 1)
		assertNoHandlerFailures(t, h)
	end)

	t:test("all convoy members leaving ends the expedition and resets the island at once", function()
		local h = Harness.new({ players = { "Alice", "Bob" } })
		local alice, bob = h.players[1], h.players[2]
		departImmediate(h, alice)
		h:advanceUntilPhase("Exploring", 20)
		mine(h, bob, "Node_Sporange")
		t:equal(h.island:FindFirstChild("Node_Sporange"):GetAttribute("HitsLeft"), 2)
		h.host:removePlayer(alice)
		t:equal(h:phase(), "Exploring")
		t:isTrue(h:attribute("EmergencyCountdown") > 0)
		h.host:removePlayer(bob)
		t:equal(h:phase(), "Station")
		t:equal(h:attribute("EmergencyCountdown"), 0)
		t:equal(h:attribute("ConvoyMembers"), 0)
		t:isTrue(near(h.train.Root.Position, 0, 5, 0))
		t:equal(h.island:FindFirstChild("Node_Sporange"):GetAttribute("HitsLeft"), 3, "island reset")
		assertNoHandlerFailures(t, h)
	end)

	t:test("passenger leaves during boarding: bonus recomputed, countdown continues", function()
		local h = Harness.new({ players = { "Alice", "Bob", "Cara" } })
		local alice, cara = h.players[1], h.players[3]
		departDefault(h, alice)
		t:equal(h:phase(), "Boarding")
		t:equal(h:attribute("ConvoyMembers"), 3)
		t:equal(h:attribute("ConvoyBonusPercent"), 10)
		h:advance(5.0)
		t:equal(h:attribute("Countdown"), 25)
		h.host:removePlayer(cara)
		t:equal(h:phase(), "Boarding")
		t:equal(h:attribute("ConvoyMembers"), 2)
		t:equal(h:attribute("ConvoyPassengers"), 1)
		t:equal(h:attribute("ConvoyBonusPercent"), 5)
		h:advanceUntilPhase("Travel", 35)
		t:equal(h:phase(), "Travel")
		t:equal(h:attribute("ConvoyMembers"), 2)
		assertNoHandlerFailures(t, h)
	end)

	t:test("chief leaves during returning: no emergency countdown, passengers finish the trip with loot", function()
		local h = Harness.new({ players = { "Alice", "Bob" } })
		local alice, bob = h.players[1], h.players[2]
		departImmediate(h, alice)
		h:advanceUntilPhase("Exploring", 20)
		mine(h, bob, "Node_BoisDeSylve")
		t:equal(profileOf(h, bob).resources.BoisDeSylve, 11)
		local returnBoard = h.island:FindFirstChild("ReturnBoard")
		h:moveNear(alice, returnBoard)
		h:advance(0.3)
		h:trigger(h:prompt(returnBoard), alice)
		t:equal(h:phase(), "Returning")
		h:advance(1.0)
		h:wait(0.25)
		h:clearNotifications(bob)
		h.host:removePlayer(alice)
		t:equal(h:phase(), "Returning")
		t:equal(h:attribute("EmergencyCountdown"), 0, "returning continues without emergency countdown")
		t:equal(h:attribute("ConvoyMembers"), 1)
		t:isTrue(hasNotification(h, bob, "Le chef de convoi est parti. Le convoi termine son retour."))
		h:advanceUntilPhase("Station", 20)
		t:equal(h:phase(), "Station")
		t:equal(h:attribute("ConvoyMembers"), 0)
		t:isTrue(near(h.train.Root.Position, 0, 5, 0))
		t:equal(profileOf(h, bob).resources.BoisDeSylve, 11, "passenger keeps loot when the chief leaves")
		t:equal(profileOf(h, bob).stats.expeditions, 1)
		assertNoHandlerFailures(t, h)
	end)

	t:test("solo chief leaving during boarding aborts immediately", function()
		local h = Harness.new({ players = { "Alice" } })
		local alice = h.players[1]
		departDefault(h, alice)
		t:equal(h:phase(), "Boarding")
		h.host:removePlayer(alice)
		t:equal(h:phase(), "Station")
		t:equal(h:attribute("ConvoyMembers"), 0)
		t:equal(h:attribute("EmergencyCountdown"), 0)
		assertNoHandlerFailures(t, h)
	end)

	t:test("simulated latency: delayed DepartRequest and ConvoyJoin are processed in order", function()
		local h = Harness.new({ players = { "Alice", "Bob", "Cara" } })
		local alice, bob = h.players[1], h.players[2]
		local board = departBoard(h)
		for _, player in h.players do
			h:moveNear(player, board)
		end
		local bobStart = h:rootPosition(bob)
		h:setLatency(0.15)
		h:fireRemote(alice, "DepartRequest", { biomeId = "Foret", openToAll = false, immediate = true })
		t:equal(h:phase(), "Station", "request still in flight")
		h:advance(0.1)
		t:equal(h:phase(), "Station", "still in flight before latency")
		h:advance(0.1)
		t:equal(h:phase(), "Travel", "request delivered after ~0.15 s")
		t:equal(h:attribute("ConvoyMembers"), 1)

		-- A late join request sent with latency arrives while already travelling: refused.
		h:wait(0.25)
		h:clearNotifications(bob)
		h:fireRemote(bob, "ConvoyJoin")
		t:equal(h:attribute("ConvoyMembers"), 1, "join still in flight")
		h:advance(0.2)
		t:isTrue(hasNotification(h, bob, "EXPEDITION_IN_PROGRESS"))
		t:equal(h:attribute("ConvoyMembers"), 1)
		h:advanceUntilPhase("Exploring", 20)
		local bobEnd = h:rootPosition(bob)
		t:isTrue(bobEnd.X == bobStart.X and bobEnd.Z == bobStart.Z, "Bob stayed at the station")
		assertNoHandlerFailures(t, h)
	end)
end
